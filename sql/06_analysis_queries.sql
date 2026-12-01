-- ============================================================================
-- 06_analysis_queries.sql
-- Consultas analíticas avanzadas sobre el esquema normalizado 4FN
-- ============================================================================

-- CONSULTA 1: Evolución mensual, variación MoM y promedio móvil de 3 meses
-- (Funciones de ventana: LAG, AVG con marco móvil, SUM acumulado)
WITH mensual AS (
    SELECT
        DATE_TRUNC('month', rv.fecha_inicio)::DATE AS mes,
        COUNT(*) AS total_victimas,
        COUNT(*) FILTER (WHERE cd.nombre_categoria <> 'DELITO DE BAJO IMPACTO') AS alto_impacto
    FROM prod.registros_victimas rv
    JOIN prod.delitos d            ON d.delito_id = rv.delito_id
    JOIN prod.categorias_delito cd ON cd.categoria_id = d.categoria_id
    GROUP BY 1
)
SELECT
    mes,
    total_victimas,
    alto_impacto,
    ROUND(100.0 * alto_impacto / NULLIF(total_victimas, 0), 2) AS pct_alto_impacto,
    ROUND(
        100.0 * (total_victimas - LAG(total_victimas) OVER (ORDER BY mes))
        / NULLIF(LAG(total_victimas) OVER (ORDER BY mes), 0),
        2
    ) AS variacion_mom_pct,
    ROUND(AVG(total_victimas) OVER (ORDER BY mes ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 1) AS promedio_movil_3m,
    SUM(total_victimas) OVER (ORDER BY mes) AS acumulado_anual
FROM mensual
ORDER BY mes;

-- CONSULTA 2: Top 3 colonias con más víctimas por cada alcaldía de la CDMX
-- (Atributo enriquecido: participación dentro de su alcaldía + DENSE_RANK particionado)
WITH conteo_colonia AS (
    SELECT
        t.nombre_territorio AS alcaldia,
        c.nombre_colonia AS colonia,
        COUNT(*) AS victimas,
        SUM(COUNT(*)) OVER (PARTITION BY t.nombre_territorio) AS total_alcaldia,
        DENSE_RANK() OVER (PARTITION BY t.nombre_territorio ORDER BY COUNT(*) DESC) AS ranking_alcaldia
    FROM prod.registros_victimas rv
    JOIN prod.colonias c    ON c.colonia_id = rv.colonia_id
    JOIN prod.territorios t ON t.territorio_id = c.territorio_id
    WHERE t.es_cdmx = TRUE
      AND c.nombre_colonia <> 'NO ESPECIFICADA'
    GROUP BY t.nombre_territorio, c.nombre_colonia
)
SELECT
    alcaldia,
    ranking_alcaldia,
    colonia,
    victimas,
    ROUND(100.0 * victimas / total_alcaldia, 2) AS pct_en_alcaldia
FROM conteo_colonia
WHERE ranking_alcaldia <= 3
ORDER BY total_alcaldia DESC, alcaldia, ranking_alcaldia;

-- CONSULTA 3: Rezago de denuncia (días entre hecho e inicio) por categoría delictiva
-- (Atributos enriquecidos: rezago_dias, tasa de denuncia oportuna <= 1 día, mediana)
WITH rezagos AS (
    SELECT
        cd.nombre_categoria,
        (rv.fecha_inicio - rv.fecha_hecho) AS rezago_dias
    FROM prod.registros_victimas rv
    JOIN prod.delitos d            ON d.delito_id = rv.delito_id
    JOIN prod.categorias_delito cd ON cd.categoria_id = d.categoria_id
    WHERE rv.fecha_hecho IS NOT NULL
)
SELECT
    nombre_categoria,
    COUNT(*) AS casos_con_fecha_hecho,
    ROUND(AVG(rezago_dias), 1) AS promedio_dias_rezago,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rezago_dias) AS mediana_dias_rezago,
    ROUND(100.0 * COUNT(*) FILTER (WHERE rezago_dias <= 1) / COUNT(*), 2) AS pct_denuncia_en_24h,
    RANK() OVER (ORDER BY PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rezago_dias) DESC) AS rank_mayor_rezago
FROM rezagos
GROUP BY nombre_categoria
HAVING COUNT(*) >= 100
ORDER BY mediana_dias_rezago DESC, promedio_dias_rezago DESC;

-- CONSULTA 4: Perfil demográfico por grupo etario y sexo con brecha porcentual por delito
-- (Atributo enriquecido: grupo_etario + participación por sexo dentro de cada categoría)
WITH demografia AS (
    SELECT
        cd.nombre_categoria,
        rv.sexo,
        CASE
            WHEN rv.edad < 18 THEN '00-17 Menores'
            WHEN rv.edad BETWEEN 18 AND 29 THEN '18-29 Jóvenes'
            WHEN rv.edad BETWEEN 30 AND 44 THEN '30-44 Adultos jóvenes'
            WHEN rv.edad BETWEEN 45 AND 59 THEN '45-59 Adultos'
            ELSE '60+ Adultos mayores'
        END AS grupo_etario,
        COUNT(*) AS victimas
    FROM prod.registros_victimas rv
    JOIN prod.delitos d            ON d.delito_id = rv.delito_id
    JOIN prod.categorias_delito cd ON cd.categoria_id = d.categoria_id
    JOIN prod.tipos_persona tp     ON tp.tipo_persona_id = rv.tipo_persona_id
    WHERE tp.nombre_tipo = 'FISICA'
      AND rv.edad IS NOT NULL
      AND rv.sexo IN ('FEMENINO', 'MASCULINO')
    GROUP BY 1, 2, 3
)
SELECT
    nombre_categoria,
    grupo_etario,
    sexo,
    victimas,
    ROUND(
        100.0 * victimas / SUM(victimas) OVER (PARTITION BY nombre_categoria, grupo_etario),
        2
    ) AS pct_sexo_en_grupo
FROM demografia
ORDER BY nombre_categoria, grupo_etario, sexo;

-- CONSULTA 5: Mapa horario por franja del día y fin de semana vs. entre semana
-- (Atributos enriquecidos: franja_horaria, tipo_dia + participación por ventana)
WITH horario AS (
    SELECT
        CASE
            WHEN EXTRACT(ISODOW FROM rv.fecha_hecho) IN (6, 7) THEN 'Fin de semana'
            ELSE 'Entre semana'
        END AS tipo_dia,
        CASE
            WHEN rv.hora_hecho >= TIME '00:00' AND rv.hora_hecho < TIME '06:00' THEN '1. Madrugada (00-06)'
            WHEN rv.hora_hecho >= TIME '06:00' AND rv.hora_hecho < TIME '12:00' THEN '2. Mañana (06-12)'
            WHEN rv.hora_hecho >= TIME '12:00' AND rv.hora_hecho < TIME '18:00' THEN '3. Tarde (12-18)'
            ELSE '4. Noche (18-24)'
        END AS franja_horaria,
        COUNT(*) AS incidentes,
        COUNT(*) FILTER (WHERE cd.nombre_categoria <> 'DELITO DE BAJO IMPACTO') AS alto_impacto
    FROM prod.registros_victimas rv
    JOIN prod.delitos d            ON d.delito_id = rv.delito_id
    JOIN prod.categorias_delito cd ON cd.categoria_id = d.categoria_id
    WHERE rv.fecha_hecho IS NOT NULL AND rv.hora_hecho IS NOT NULL
    GROUP BY 1, 2
)
SELECT
    tipo_dia,
    franja_horaria,
    incidentes,
    alto_impacto,
    ROUND(100.0 * incidentes / SUM(incidentes) OVER (PARTITION BY tipo_dia), 2) AS pct_en_tipo_dia,
    ROUND(100.0 * alto_impacto / NULLIF(incidentes, 0), 2) AS tasa_alto_impacto_pct
FROM horario
ORDER BY tipo_dia, franja_horaria;