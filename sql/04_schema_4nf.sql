-- ============================================================================
-- 04_schema_4nf.sql
-- Esquema relacional normalizado en 4FN (esquema prod)
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS prod;

DROP TABLE IF EXISTS prod.registros_victimas CASCADE;
DROP TABLE IF EXISTS prod.colonias CASCADE;
DROP TABLE IF EXISTS prod.territorios CASCADE;
DROP TABLE IF EXISTS prod.delitos CASCADE;
DROP TABLE IF EXISTS prod.categorias_delito CASCADE;
DROP TABLE IF EXISTS prod.competencias CASCADE;
DROP TABLE IF EXISTS prod.tipos_persona CASCADE;
DROP TABLE IF EXISTS prod.calidades_juridicas CASCADE;

CREATE TABLE prod.categorias_delito (
    categoria_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_categoria VARCHAR(120) NOT NULL UNIQUE
);

-- Un delito en FGJ puede reclasificarse históricamente o asociarse a una categoría;
-- UNIQUE(nombre_delito, categoria_id) garantiza carga sin pérdidas y sin duplicados.
CREATE TABLE prod.delitos (
    delito_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_delito VARCHAR(250) NOT NULL,
    categoria_id  INTEGER NOT NULL REFERENCES prod.categorias_delito(categoria_id)
                  ON UPDATE CASCADE ON DELETE RESTRICT,
    UNIQUE (nombre_delito, categoria_id)
);

CREATE TABLE prod.competencias (
    competencia_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_competencia VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE prod.territorios (
    territorio_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_territorio VARCHAR(120) NOT NULL UNIQUE,
    es_cdmx           BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE prod.colonias (
    colonia_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_colonia VARCHAR(180) NOT NULL,
    territorio_id  INTEGER NOT NULL REFERENCES prod.territorios(territorio_id)
                   ON UPDATE CASCADE ON DELETE RESTRICT,
    UNIQUE (nombre_colonia, territorio_id)
);

CREATE TABLE prod.tipos_persona (
    tipo_persona_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_tipo     VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE prod.calidades_juridicas (
    calidad_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_calidad VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE prod.registros_victimas (
    registro_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha_inicio    DATE NOT NULL,
    hora_inicio     TIME,
    fecha_hecho     DATE,
    hora_hecho      TIME,
    sexo            VARCHAR(20) NOT NULL CHECK (sexo IN ('FEMENINO', 'MASCULINO', 'NO ESPECIFICADO')),
    edad            SMALLINT CHECK (edad IS NULL OR (edad BETWEEN 0 AND 120)),
    latitud         NUMERIC(10, 7) CHECK (latitud IS NULL OR (latitud BETWEEN 14.5 AND 32.8)),
    longitud        NUMERIC(10, 7) CHECK (longitud IS NULL OR (longitud BETWEEN -118.4 AND -86.7)),
    delito_id       INTEGER NOT NULL REFERENCES prod.delitos(delito_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    competencia_id  INTEGER NOT NULL REFERENCES prod.competencias(competencia_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    colonia_id      INTEGER NOT NULL REFERENCES prod.colonias(colonia_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    tipo_persona_id INTEGER NOT NULL REFERENCES prod.tipos_persona(tipo_persona_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    calidad_id      INTEGER NOT NULL REFERENCES prod.calidades_juridicas(calidad_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CHECK (fecha_hecho IS NULL OR fecha_hecho <= fecha_inicio),
    CHECK ((latitud IS NULL AND longitud IS NULL) OR (latitud IS NOT NULL AND longitud IS NOT NULL))
);

-- Índices para acelerar consultas analíticas y endpoints de la API
CREATE INDEX idx_rv_fecha_inicio    ON prod.registros_victimas (fecha_inicio);
CREATE INDEX idx_rv_delito_id       ON prod.registros_victimas (delito_id);
CREATE INDEX idx_rv_colonia_id      ON prod.registros_victimas (colonia_id);
CREATE INDEX idx_rv_sexo_edad       ON prod.registros_victimas (sexo, edad);
CREATE INDEX idx_delitos_cat        ON prod.delitos (categoria_id);
CREATE INDEX idx_colonias_terr      ON prod.colonias (territorio_id);