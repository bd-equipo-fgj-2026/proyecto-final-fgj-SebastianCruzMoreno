-- ============================================================================
-- 01_staging_load.sql
-- Creación de esquema staging y carga preliminar desde CSV oficial FGJ CDMX
-- Descarga previa sugerida en terminal:
--   mkdir -p data
--   curl -L https://archivo.datos.cdmx.gob.mx/FGJ/victimas/victimasFGJ_2023.csv -o data/victimasFGJ_2023.csv
-- Ejecución con psql:
--   psql -U postgres -d proyecto_fgj -f sql/01_staging_load.sql
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS staging;

DROP TABLE IF EXISTS staging.stg_victimas_raw;

CREATE TABLE staging.stg_victimas_raw (
    anio_inicio       TEXT,
    mes_inicio        TEXT,
    fecha_inicio      TEXT,
    hora_inicio       TEXT,
    anio_hecho        TEXT,
    mes_hecho         TEXT,
    fecha_hecho       TEXT,
    hora_hecho        TEXT,
    delito            TEXT,
    categoria_delito  TEXT,
    sexo              TEXT,
    edad              TEXT,
    tipo_persona      TEXT,
    calidad_juridica  TEXT,
    competencia       TEXT,
    colonia_hecho     TEXT,
    colonia_catalogo  TEXT,
    alcaldia_hecho    TEXT,
    alcaldia_catalogo TEXT,
    municipio_hecho   TEXT,
    latitud           TEXT,
    longitud          TEXT
);

-- Carga masiva desde cliente psql (ajusta la ruta si ejecutas desde otro directorio)
\copy staging.stg_victimas_raw FROM 'data/victimasFGJ_2023.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- Verificación inicial de volumen
SELECT COUNT(*) AS total_registros_cargados FROM staging.stg_victimas_raw;