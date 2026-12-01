-- ============================================================================
-- 02_eda_queries.sql
-- Análisis Exploratorio de Datos (EDA) exclusivamente con SQL
-- ============================================================================

-- 1. ATRIBUTOS CON VALORES ÚNICOS (cardinalidad vs total de filas)
SELECT
    COUNT(*) AS total_filas,
    COUNT(DISTINCT fecha_inicio || hora_inicio || delito || COALESCE(latitud,'')) AS combo_casi_unico,
    COUNT(DISTINCT anio_inicio)       AS uniq_anio_inicio,
    COUNT(DISTINCT mes_inicio)        AS uniq_mes_inicio,
    COUNT(DISTINCT fecha_inicio)      AS uniq_fecha_inicio,
    COUNT(DISTINCT delito)            AS uniq_delito,
    COUNT(DISTINCT categoria_delito)  AS uniq_categoria_delito,
    COUNT(DISTINCT sexo)              AS uniq_sexo,
    COUNT(DISTINCT tipo_persona)      AS uniq_tipo_persona,
    COUNT(DISTINCT calidad_juridica)  AS uniq_calidad_juridica,
    COUNT(DISTINCT competencia)       AS uniq_competencia,
    COUNT(DISTINCT colonia_catalogo)  AS uniq_colonia_catalogo,
    COUNT(DISTINCT alcaldia_catalogo) AS uniq_alcaldia_catalogo
FROM staging.stg_victimas_raw;
-- Nota: Ninguna columna individual posee valores 100% únicos; por ello se requerirá una llave subrogada.

-- 2. RANGO DE FECHAS (mínimas y máximas válidas)
SELECT
    MIN(fecha_inicio::DATE) FILTER (WHERE fecha_inicio ~ '^\d{4}-\d{2}-\d{2}$') AS min_fecha_inicio,
    MAX(fecha_inicio::DATE) FILTER (WHERE fecha_inicio ~ '^\d{4}-\d{2}-\d{2}$') AS max_fecha_inicio,
    MIN(fecha_hecho::DATE)  FILTER (WHERE fecha_hecho  ~ '^\d{4}-\d{2}-\d{2}$') AS min_fecha_hecho,
    MAX(fecha_hecho::DATE)  FILTER (WHERE fecha_hecho  ~ '^\d{4}-\d{2}-\d{2}$') AS max_fecha_hecho
FROM staging.stg_victimas_raw;

-- 3. ESTADÍSTICAS NUMÉRICAS (mínimo, máximo y promedio de atributos numéricos)
WITH nums AS (
    SELECT
        CASE WHEN edad ~ '^-?\d+(\.\d+)?$' THEN edad::NUMERIC END AS edad_num,
        CASE WHEN latitud ~ '^-?\d+(\.\d+)?$' THEN latitud::NUMERIC END AS lat_num,
        CASE WHEN longitud ~ '^-?\d+(\.\d+)?$' THEN longitud::NUMERIC END AS lon_num,
        CASE WHEN anio_hecho ~ '^\d{4}$' THEN anio_hecho::INT END AS anio_h
    FROM staging.stg_victimas_raw
)
SELECT
    'edad' AS variable, MIN(edad_num) AS minimo, MAX(edad_num) AS maximo, ROUND(AVG(edad_num), 2) AS promedio, COUNT(edad_num) AS validos FROM nums
UNION ALL
SELECT 'latitud',  MIN(lat_num), MAX(lat_num), ROUND(AVG(lat_num), 6), COUNT(lat_num) FROM nums
UNION ALL
SELECT 'longitud', MIN(lon_num), MAX(lon_num), ROUND(AVG(lon_num), 6), COUNT(lon_num) FROM nums
UNION ALL
SELECT 'anio_hecho', MIN(anio_h), MAX(anio_h), ROUND(AVG(anio_h), 2), COUNT(anio_h) FROM nums;

-- 4. DUPLICADOS CATEGÓRICOS (variaciones de mayúsculas/espacios y discrepancias crudo vs catálogo)
SELECT
    UPPER(TRIM(colonia_hecho)) AS colonia_normalizada,
    COUNT(DISTINCT colonia_hecho) AS variantes_escritura,
    ARRAY_AGG(DISTINCT colonia_hecho) AS ejemplos_variantes
FROM staging.stg_victimas_raw
WHERE colonia_hecho IS NOT NULL AND UPPER(TRIM(colonia_hecho)) NOT IN ('', 'NA')
GROUP BY UPPER(TRIM(colonia_hecho))
HAVING COUNT(DISTINCT colonia_hecho) > 1
LIMIT 20;

-- Filas exactamente duplicadas en las 22 columnas
SELECT COUNT(*) AS grupos_duplicados, COALESCE(SUM(cnt - 1), 0) AS filas_repetidas_extra
FROM (
    SELECT COUNT(*) AS cnt
    FROM staging.stg_victimas_raw
    GROUP BY
        anio_inicio, mes_inicio, fecha_inicio, hora_inicio,
        anio_hecho, mes_hecho, fecha_hecho, hora_hecho,
        delito, categoria_delito, sexo, edad, tipo_persona,
        calidad_juridica, competencia, colonia_hecho, colonia_catalogo,
        alcaldia_hecho, alcaldia_catalogo, municipio_hecho, latitud, longitud
    HAVING COUNT(*) > 1
) dup;

-- 5. COLUMNAS REDUNDANTES (verificación de derivación exacta)
SELECT
    COUNT(*) FILTER (WHERE fecha_inicio ~ '^\d{4}-\d{2}-\d{2}$' AND anio_inicio ~ '^\d{4}$'
                     AND EXTRACT(YEAR FROM fecha_inicio::DATE) <> anio_inicio::INT) AS discrepancias_anio_inicio,
    COUNT(*) FILTER (WHERE fecha_hecho ~ '^\d{4}-\d{2}-\d{2}$' AND anio_hecho ~ '^\d{4}$'
                     AND EXTRACT(YEAR FROM fecha_hecho::DATE) <> anio_hecho::INT) AS discrepancias_anio_hecho,
    COUNT(*) FILTER (WHERE UPPER(TRIM(COALESCE(alcaldia_hecho,''))) <> UPPER(TRIM(COALESCE(alcaldia_catalogo,'')))) AS diferencias_alcaldia_crudo_vs_catalogo,
    COUNT(*) FILTER (WHERE UPPER(TRIM(COALESCE(colonia_hecho,''))) <> UPPER(TRIM(COALESCE(colonia_catalogo,'')))) AS diferencias_colonia_crudo_vs_catalogo
FROM staging.stg_victimas_raw;

-- 6. DISTRIBUCIÓN CATEGÓRICA
-- 6a. Categoría de delito
SELECT categoria_delito, COUNT(*) AS registros,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS porcentaje
FROM staging.stg_victimas_raw
GROUP BY categoria_delito
ORDER BY registros DESC;

-- 6b. Sexo y Tipo de persona
SELECT sexo, tipo_persona, COUNT(*) AS registros
FROM staging.stg_victimas_raw
GROUP BY sexo, tipo_persona
ORDER BY registros DESC;

-- 6c. Calidad jurídica y Competencia
SELECT calidad_juridica, COUNT(*) AS registros FROM staging.stg_victimas_raw GROUP BY calidad_juridica ORDER BY registros DESC;
SELECT competencia, COUNT(*) AS registros      FROM staging.stg_victimas_raw GROUP BY competencia      ORDER BY registros DESC;

-- 6d. Alcaldía catálogo
SELECT alcaldia_catalogo, COUNT(*) AS registros
FROM staging.stg_victimas_raw
GROUP BY alcaldia_catalogo
ORDER BY registros DESC;

-- 7. VALORES NULOS Y PSEUDONULOS ('NA', '', 'SE DESCONOCE') POR COLUMNA
SELECT
    col_name,
    COUNT(*) FILTER (
        WHERE col_val IS NULL
           OR TRIM(col_val) = ''
           OR UPPER(TRIM(col_val)) IN ('NA', 'N/A', 'NULL', 'SE DESCONOCE', 'SIN DATO')
    ) AS nulos_o_faltantes,
    ROUND(100.0 * COUNT(*) FILTER (
        WHERE col_val IS NULL
           OR TRIM(col_val) = ''
           OR UPPER(TRIM(col_val)) IN ('NA', 'N/A', 'NULL', 'SE DESCONOCE', 'SIN DATO')
    ) / COUNT(*), 2) AS pct_faltante
FROM staging.stg_victimas_raw r,
LATERAL (VALUES
    ('anio_inicio', r.anio_inicio), ('mes_inicio', r.mes_inicio),
    ('fecha_inicio', r.fecha_inicio), ('hora_inicio', r.hora_inicio),
    ('anio_hecho', r.anio_hecho), ('mes_hecho', r.mes_hecho),
    ('fecha_hecho', r.fecha_hecho), ('hora_hecho', r.hora_hecho),
    ('delito', r.delito), ('categoria_delito', r.categoria_delito),
    ('sexo', r.sexo), ('edad', r.edad),
    ('tipo_persona', r.tipo_persona), ('calidad_juridica', r.calidad_juridica),
    ('competencia', r.competencia), ('colonia_hecho', r.colonia_hecho),
    ('colonia_catalogo', r.colonia_catalogo), ('alcaldia_hecho', r.alcaldia_hecho),
    ('alcaldia_catalogo', r.alcaldia_catalogo), ('municipio_hecho', r.municipio_hecho),
    ('latitud', r.latitud), ('longitud', r.longitud)
) AS v(col_name, col_val)
GROUP BY col_name
ORDER BY nulos_o_faltantes DESC;

-- 8. DETECCIÓN DE INCONSISTENCIAS
SELECT
    COUNT(*) FILTER (
        WHERE fecha_inicio ~ '^\d{4}-\d{2}-\d{2}$'
          AND fecha_hecho  ~ '^\d{4}-\d{2}-\d{2}$'
          AND fecha_hecho::DATE > fecha_inicio::DATE
    ) AS hecho_posterior_a_inicio,
    COUNT(*) FILTER (
        WHERE edad ~ '^-?\d+(\.\d+)?$'
          AND (edad::NUMERIC < 0 OR edad::NUMERIC > 120)
    ) AS edad_fuera_de_rango,
    COUNT(*) FILTER (
        WHERE UPPER(TRIM(tipo_persona)) = 'MORAL'
          AND edad ~ '^\d+(\.\d+)?$'
    ) AS persona_moral_con_edad,
    COUNT(*) FILTER (
        WHERE latitud ~ '^-?\d+(\.\d+)?$' AND longitud ~ '^-?\d+(\.\d+)?$'
          AND (latitud::NUMERIC NOT BETWEEN 19.0 AND 19.7 OR longitud::NUMERIC NOT BETWEEN -99.45 AND -98.9)
    ) AS coordenadas_fuera_cdmx,
    COUNT(*) FILTER (
        WHERE fecha_hecho ~ '^\d{4}-\d{2}-\d{2}$'
          AND fecha_hecho::DATE < DATE '1920-01-01'
    ) AS fecha_hecho_historica_anomala
FROM staging.stg_victimas_raw;