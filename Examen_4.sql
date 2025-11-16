USE Monedas;
GO


WITH CTE_Paises AS (
    SELECT 
        m.Id AS IdMoneda,
        COUNT(p.Id) AS CantPais
    FROM Moneda m
    LEFT JOIN Pais p ON p.IdMoneda = m.Id
    GROUP BY m.Id
),

CTE_UltimaFecha AS (
    SELECT 
        IdMoneda,
        MAX(Fecha) AS UltimaFecha
    FROM CambioMoneda
    GROUP BY IdMoneda
),

CTE_UltimoValor AS (
    SELECT 
        uf.IdMoneda,
        uf.UltimaFecha,
        (
            SELECT TOP 1 cm.Cambio
            FROM CambioMoneda cm
            WHERE cm.IdMoneda = uf.IdMoneda
              AND cm.Fecha = uf.UltimaFecha
        ) AS UltimoCambio
    FROM CTE_UltimaFecha uf
),

CTE_Prom30 AS (
    SELECT
        m.Id AS IdMoneda,
        AVG(cm.Cambio) AS Promedio30Dias
    FROM Moneda m
    LEFT JOIN CambioMoneda cm 
        ON cm.IdMoneda = m.Id
       AND cm.Fecha >= DATEADD(DAY, -30, GETDATE())
    GROUP BY m.Id
),

CTE_Volatilidad AS (
    SELECT
        cm.IdMoneda,
        STDEV(cm.Cambio) AS Desviacion
    FROM CambioMoneda cm
    GROUP BY cm.IdMoneda
)

SELECT 
    m.Id,
    m.Moneda,
    m.Sigla,

    ISNULL(cp.CantPais, 0) AS CantidadPaises,

    uv.UltimaFecha,
    uv.UltimoCambio,

    p30.Promedio30Dias,

    CASE 
        WHEN v.Desviacion IS NULL THEN 'Sin datos'
        WHEN v.Desviacion < 1 THEN 'Baja'
        WHEN v.Desviacion BETWEEN 1 AND 5 THEN 'Media'
        ELSE 'Alta'
    END AS Volatilidad,

    RANK() OVER (ORDER BY cp.CantPais DESC) AS RankingUso

FROM Moneda m
LEFT JOIN CTE_Paises cp ON m.Id = cp.IdMoneda
LEFT JOIN CTE_UltimoValor uv ON m.Id = uv.IdMoneda
LEFT JOIN CTE_Prom30 p30 ON m.Id = p30.IdMoneda
LEFT JOIN CTE_Volatilidad v ON m.Id = v.IdMoneda

ORDER BY cp.CantPais DESC, m.Moneda;
GO
