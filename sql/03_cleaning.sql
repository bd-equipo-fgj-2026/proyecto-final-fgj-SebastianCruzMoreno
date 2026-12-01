-- ============================================================================
-- 03_cleaning.sql
-- Limpieza, estandarización y tipado estricto en PostgreSQL
-- ============================================================================

DROP TABLE IF EXISTS staging.stg_victimas_clean;

CREATE TABLE staging.stg_victimas_clean AS
WITH base AS (
    SELECT
        ROW_NUMBER() OVER () AS row_id,

        -- Fechas y horas tipadas de forma segura
        CASE WHEN fecha_inicio ~ '^\d{4}-\d{2}-\d{2}$' THEN fecha_inicio::DATE END AS fecha_inicio,
        CASE WHEN hora_inicio  ~ '^\d{2}:\d{2}(:\d{2})?$' THEN hora_inicio::TIME END AS hora_inicio,
        CASE WHEN fecha_hecho  ~ '^\d{4}-\d{2}-\d{2}$'
              AND fecha_hecho::DATE >= DATE '1920-01-01' THEN fecha_hecho::DATE END AS fecha_hecho_raw,
        CASE WHEN hora_hecho   ~ '^\d{2}:\d{2}(:\d{2})?$' THEN hora_hecho::TIME END AS hora_hecho,

        -- Catálogos delictivos estandarizados
        COALESCE(NULLIF(NULLIF(UPPER(TRIM(delito)), ''), 'NA'), 'NO ESPECIFICADO') AS delito,
        COALESCE(NULLIF(NULLIF(UPPER(TRIM(categoria_delito)), ''), 'NA'), 'NO ESPECIFICADA') AS categoria_delito,
        COALESCE(NULLIF(NULLIF(UPPER(TRIM(competencia)), ''), 'NA'), 'NO ESPECIFICADA') AS competencia,

        -- Perfil de víctima
        CASE
            WHEN UPPER(TRIM(sexo)) IN ('FEMENINO', 'F') THEN 'FEMENINO'
            WHEN UPPER(TRIM(sexo)) IN ('MASCULINO', 'M') THEN 'MASCULINO'
            ELSE 'NO ESPECIFICADO'
        END AS sexo,
        CASE
            WHEN UPPER(TRIM(tipo_persona)) = 'MORAL' THEN NULL
            WHEN edad ~ '^\d+(\.\d+)?$' AND FLOOR(edad::NUMERIC) BETWEEN 0 AND 120
                THEN FLOOR(edad::NUMERIC)::SMALLINT
            ELSE NULL
        END AS edad,
        COALESCE(NULLIF(NULLIF(UPPER(TRIM(tipo_persona)), ''), 'NA'), 'NO ESPECIFICADO') AS tipo_persona,
        COALESCE(NULLIF(NULLIF(UPPER(TRIM(calidad_juridica)), ''), 'NA'), 'NO ESPECIFICADA') AS calidad_juridica,

        -- Geografía: prioriza catálogo oficial sobre captura cruda
        COALESCE(
            NULLIF(NULLIF(UPPER(TRIM(alcaldia_catalogo)), ''), 'NA'),
            NULLIF(NULLIF(UPPER(TRIM(alcaldia_hecho)), ''), 'NA'),
            NULLIF(NULLIF(UPPER(TRIM(municipio_hecho)), ''), 'NA'),
            'NO ESPECIFICADO'
        ) AS nombre_territorio,
        CASE
            WHEN NULLIF(NULLIF(UPPER(TRIM(alcaldia_catalogo)), ''), 'NA') IS NOT NULL
                 AND UPPER(TRIM(alcaldia_catalogo)) <> 'FUERA DE CDMX'
            THEN TRUE
            ELSE FALSE
        END AS es_cdmx,
        COALESCE(
            NULLIF(NULLIF(UPPER(TRIM(colonia_catalogo)), ''), 'NA'),
            NULLIF(NULLIF(UPPER(TRIM(colonia_hecho)), ''), 'NA'),
            'NO ESPECIFICADA'
        ) AS nombre_colonia,

        -- Coordenadas válidas dentro de México (evita ceros y outliers imposibles)
        CASE
            WHEN latitud ~ '^-?\d+(\.\d+)?$' AND latitud::NUMERIC BETWEEN 14.5 AND 32.8
            THEN ROUND(latitud::NUMERIC, 7)
        END AS latitud,
        CASE
            WHEN longitud ~ '^-?\d+(\.\d+)?$' AND longitud::NUMERIC BETWEEN -118.4 AND -86.7
            THEN ROUND(longitud::NUMERIC, 7)
        END AS longitud
    FROM staging.stg_victimas_raw
)
SELECT
    row_id,
    fecha_inicio,
    hora_inicio,
    -- Si fecha_hecho > fecha_inicio se marca NULL para no contaminar rezagos negativos
    CASE
        WHEN fecha_hecho_raw IS NOT NULL AND fecha_inicio IS NOT NULL AND fecha_hecho_raw > fecha_inicio
        THEN NULL
        ELSE fecha_hecho_raw
    END AS fecha_hecho,
    hora_hecho,
    delito,
    categoria_delito,
    competencia,
    sexo,
    edad,
    tipo_persona,
    calidad_juridica,
    nombre_territorio,
    es_cdmx,
    nombre_colonia,
    -- Solo conserva par de coordenadas si ambos componentes son válidos
    CASE WHEN latitud IS NOT NULL AND longitud IS NOT NULL THEN latitud  END AS latitud,
    CASE WHEN latitud IS NOT NULL AND longitud IS NOT NULL THEN longitud END AS longitud
FROM base
WHERE fecha_inicio IS NOT NULL;

-- Verificación post-limpieza
SELECT COUNT(*) AS registros_limpios FROM staging.stg_victimas_clean;