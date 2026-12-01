-- ============================================================================
-- 05_load_normalized.sql
-- Carga ETL en orden topológico desde staging.stg_victimas_clean hacia prod (4FN)
-- ============================================================================

BEGIN;

-- 1. Catálogos independientes (nivel raíz)
INSERT INTO prod.categorias_delito (nombre_categoria)
SELECT DISTINCT categoria_delito
FROM staging.stg_victimas_clean
ON CONFLICT (nombre_categoria) DO NOTHING;

INSERT INTO prod.competencias (nombre_competencia)
SELECT DISTINCT competencia
FROM staging.stg_victimas_clean
ON CONFLICT (nombre_competencia) DO NOTHING;

INSERT INTO prod.territorios (nombre_territorio, es_cdmx)
SELECT
    nombre_territorio,
    BOOL_OR(es_cdmx) AS es_cdmx
FROM staging.stg_victimas_clean
GROUP BY nombre_territorio
ON CONFLICT (nombre_territorio) DO NOTHING;

INSERT INTO prod.tipos_persona (nombre_tipo)
SELECT DISTINCT tipo_persona
FROM staging.stg_victimas_clean
ON CONFLICT (nombre_tipo) DO NOTHING;

INSERT INTO prod.calidades_juridicas (nombre_calidad)
SELECT DISTINCT calidad_juridica
FROM staging.stg_victimas_clean
ON CONFLICT (nombre_calidad) DO NOTHING;

-- 2. Catálogos dependientes (nivel 2)
INSERT INTO prod.delitos (nombre_delito, categoria_id)
SELECT DISTINCT
    s.delito,
    c.categoria_id
FROM staging.stg_victimas_clean s
JOIN prod.categorias_delito c
  ON c.nombre_categoria = s.categoria_delito
ON CONFLICT (nombre_delito, categoria_id) DO NOTHING;

INSERT INTO prod.colonias (nombre_colonia, territorio_id)
SELECT DISTINCT
    s.nombre_colonia,
    t.territorio_id
FROM staging.stg_victimas_clean s
JOIN prod.territorios t
  ON t.nombre_territorio = s.nombre_territorio
ON CONFLICT (nombre_colonia, territorio_id) DO NOTHING;

-- 3. Tabla de hechos (nivel 3)
INSERT INTO prod.registros_victimas (
    fecha_inicio, hora_inicio, fecha_hecho, hora_hecho,
    sexo, edad, latitud, longitud,
    delito_id, competencia_id, colonia_id, tipo_persona_id, calidad_id
)
SELECT
    s.fecha_inicio,
    s.hora_inicio,
    s.fecha_hecho,
    s.hora_hecho,
    s.sexo,
    s.edad,
    s.latitud,
    s.longitud,
    d.delito_id,
    comp.competencia_id,
    col.colonia_id,
    tp.tipo_persona_id,
    cj.calidad_id
FROM staging.stg_victimas_clean s
JOIN prod.categorias_delito cd ON cd.nombre_categoria = s.categoria_delito
JOIN prod.delitos d            ON d.nombre_delito = s.delito AND d.categoria_id = cd.categoria_id
JOIN prod.competencias comp    ON comp.nombre_competencia = s.competencia
JOIN prod.territorios t        ON t.nombre_territorio = s.nombre_territorio
JOIN prod.colonias col         ON col.nombre_colonia = s.nombre_colonia AND col.territorio_id = t.territorio_id
JOIN prod.tipos_persona tp     ON tp.nombre_tipo = s.tipo_persona
JOIN prod.calidades_juridicas cj ON cj.nombre_calidad = s.calidad_juridica;

COMMIT;

-- Validación de integridad de carga (conteos deben coincidir exactamente)
SELECT
    (SELECT COUNT(*) FROM staging.stg_victimas_clean) AS filas_staging_limpio,
    (SELECT COUNT(*) FROM prod.registros_victimas)    AS filas_prod_4fn;