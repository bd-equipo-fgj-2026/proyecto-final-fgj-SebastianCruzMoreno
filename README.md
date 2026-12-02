# Análisis Relacional de Víctimas en Carpetas de Investigación (FGJ CDMX 2023)
### Sebastian Cruz Moreno 224970

Proyecto final de la materia **Bases de Datos (COM-12101-001)**. Implementa el ciclo completo de ingeniería de datos relacionales en **PostgreSQL** (exclusivamente con SQL para ingesta, análisis exploratorio, limpieza, normalización hasta 4FN y analítica avanzada) y expone operaciones CRUD mediante **FastAPI**.

## Estructura del Repositorio

```text
proyecto-final-fgj/
├── README.md
├── .gitignore
├── sql/
│   ├── 01_staging_load.sql
│   ├── 02_eda_queries.sql
│   ├── 03_cleaning.sql
│   ├── 04_schema_4nf.sql
│   ├── 05_load_normalized.sql
│   └── 06_analysis_queries.sql
├── docs/
│   ├── resultados_eda.txt
│   └── resultados_analisis.txt
└── api/
    ├── requirements.txt
    ├── database.py
    ├── models.py
    ├── schemas.py
    └── main.py
```

---

## 1. Conjunto de Datos

* **Portal oficial:** [Víctimas en carpetas de investigación FGJ - Datos Abiertos CDMX](https://datos.cdmx.gob.mx/dataset/victimas-en-carpetas-de-investigacion-fgj)
* **Descarga directa (CSV 2023):** [victimasFGJ_2023.csv](https://archivo.datos.cdmx.gob.mx/FGJ/victimas/victimasFGJ_2023.csv)

### Descripción general
* **Resumen:** Contiene los registros desagregados a nivel víctima de las carpetas de investigación iniciadas ante el Ministerio Público en la Ciudad de México durante el periodo del 1 de enero al 31 de diciembre de 2023. Incluye información temporal del hecho y de la denuncia, tipificación delictiva, perfil demográfico y jurídico de la víctima, así como ubicación geográfica.
* **Origen y Autoría:** Recolectado y consolidado por la **Fiscalía General de Justicia de la Ciudad de México (FGJCDMX)** y publicado por la **Agencia Digital de Innovación Pública (ADIP)**.
* **Justificación:** Responder a las obligaciones de transparencia proactiva y rendición de cuentas en procuración de justicia, permitiendo diagnosticar incidencia delictiva, brechas de denuncia y vulnerabilidad demográfica y territorial para diseñar políticas públicas de seguridad.
* **Disponibilidad y Acceso:** Acceso público, abierto y gratuito en formato CSV vía CKAN en el Portal de Datos Abiertos de la CDMX (`datos.cdmx.gob.mx`) y descarga directa desde `archivo.datos.cdmx.gob.mx`.
* **Periodicidad de Actualización:** Actualización periódica (mensual/trimestral según corte de consolidación estadística de la FGJCDMX), con archivos históricos separados por año y un archivo acumulado.
* **Dimensiones:** **254,940 filas** y **22 columnas**.

### Diccionario de Datos (22 atributos originales)

| # | Campo | Tipo original | Descripción técnica |
| :-: | :--- | :--- | :--- |
| 1 | `anio_inicio` | Texto / Entero | Año en que se inició formalmente la carpeta de investigación. |
| 2 | `mes_inicio` | Texto | Nombre del mes en que se inició la carpeta. |
| 3 | `fecha_inicio` | Fecha (`YYYY-MM-DD`) | Fecha exacta de apertura de la carpeta ante el Ministerio Público. |
| 4 | `hora_inicio` | Hora (`HH:MM:SS`) | Hora de registro de la carpeta. |
| 5 | `anio_hecho` | Texto / Entero | Año en que ocurrió el presunto hecho delictivo. |
| 6 | `mes_hecho` | Texto | Nombre del mes en que ocurrió el hecho. |
| 7 | `fecha_hecho` | Fecha (`YYYY-MM-DD`) | Fecha reportada de ocurrencia del hecho delictivo. |
| 8 | `hora_hecho` | Hora (`HH:MM:SS`) | Hora aproximada de ocurrencia del hecho. |
| 9 | `delito` | Texto | Denominación específica del delito conforme al Código Penal. |
| 10 | `categoria_delito` | Texto | Clasificación agregada del delito (alto impacto vs. bajo impacto). |
| 11 | `sexo` | Texto | Sexo registrado de la víctima (`Femenino`, `Masculino`, `NA`). |
| 12 | `edad` | Texto / Entero | Edad en años cumplidos de la víctima al momento del registro. |
| 13 | `tipo_persona` | Texto | Naturaleza jurídica de la víctima (`FISICA`, `MORAL`). |
| 14 | `calidad_juridica` | Texto | Rol procesal de la persona en la carpeta (`DENUNCIANTE Y VICTIMA`, `OFENDIDO`, `VICTIMA`, `LESIONADO`, `CADAVER`). |
| 15 | `competencia` | Texto | Ámbito jurisdiccional (`FUERO COMUN`, `HECHO NO DELICTIVO`, `INCOMPETENCIA`). |
| 16 | `colonia_hecho` | Texto | Nombre de la colonia capturado originalmente (sin estandarizar). |
| 17 | `colonia_catalogo` | Texto | Nombre de la colonia homologado contra el catálogo geográfico oficial. |
| 18 | `alcaldia_hecho` | Texto | Alcaldía o municipio capturado originalmente. |
| 19 | `alcaldia_catalogo` | Texto | Alcaldía de la CDMX homologada contra el catálogo oficial. |
| 20 | `municipio_hecho` | Texto | Municipio donde ocurrió el hecho (incluye alcaldías CDMX y municipios foráneos). |
| 21 | `latitud` | Numérico | Coordenada geográfica de latitud (WGS84) del lugar del hecho. |
| 22 | `longitud` | Numérico | Coordenada geográfica de longitud (WGS84) del lugar del hecho. |

### Clasificación de variables
* **Variables Cuantitativas:** `edad` (discreta de razón), `latitud` y `longitud` (continuas geográficas), `anio_inicio` y `anio_hecho` (discretas temporales).
* **Variables Cualitativas:** `delito`, `categoria_delito`, `sexo`, `tipo_persona`, `calidad_juridica`, `competencia`, `colonia_catalogo`, `alcaldia_catalogo`, `municipio_hecho`, `mes_inicio`, `mes_hecho`.
* **Texto No Estructurado:** No existen narrativas extensas libres; sin embargo, `colonia_hecho` y `alcaldia_hecho` contienen texto semiestructurado capturado manualmente con variaciones ortográficas, abreviaturas y faltas de acentuación.
* **Series Temporales:** Dos ejes temporales paralelos: momento de denuncia (`fecha_inicio`, `hora_inicio`) y momento del incidente (`fecha_hecho`, `hora_hecho`), que habilitan análisis de estacionalidad y cálculo del rezago entre ocurrencia y denuncia.

### Visión Estratégica
El objetivo principal es transformar el registro plano de víctimas en un esquema relacional normalizado en 4FN que permita medir con precisión: (1) la concentración territorial y temporal de delitos de alto impacto, (2) el perfil demográfico más afectado por tipo de delito, y (3) el rezago en días entre la ocurrencia del hecho y su denuncia formal. Se implementa mediante un pipeline reproducible en PostgreSQL (`staging` → `prod`) y una API REST en FastAPI para consulta y mantenimiento transaccional.

### Consideraciones Éticas
* **Privacidad y anonimización:** Aunque el conjunto omite nombres, CURP y domicilios exactos, la combinación de coordenadas (`latitud`, `longitud`), fecha/hora y edad puede representar un riesgo de reidentificación indirecta en delitos poco frecuentes; los resultados deben reportarse de forma agregada.
* **Subregistro (cifra negra):** Los datos solo reflejan delitos denunciados ante el Ministerio Público. No representan la totalidad del fenómeno delictivo y están sujetos a sesgos de acceso a la justicia y desconfianza institucional.
* **Estigmatización territorial:** Los rankings por colonia o alcaldía deben interpretarse considerando densidad poblacional y población flotante (ej. zonas céntricas y comerciales) para evitar conclusiones sesgadas.

---

## 2. Limpieza, Carga Preliminar y Análisis Exploratorio (SQL)

### Descripción de scripts
* `sql/01_staging_load.sql`: Crea el esquema `staging` y la tabla cruda `staging.stg_victimas_raw` con las 22 columnas en tipo `TEXT` para evitar errores de ingesta por cadenas `'NA'` o fechas faltantes, e importa el CSV mediante `\copy`.
* `sql/02_eda_queries.sql`: Ejecuta el diagnóstico exploratorio de 8 puntos exclusivamente en SQL (cardinalidad, rango de fechas, estadísticas numéricas, duplicados, columnas redundantes, distribuciones categóricas, nulos/pseudonulos e inconsistencias lógicas).
* `sql/03_cleaning.sql`: Genera `staging.stg_victimas_clean` aplicando tipado estricto (`DATE`, `TIME`, `SMALLINT`, `NUMERIC`), estandarización en mayúsculas, eliminación de columnas derivadas/crudas redundantes (`anio_*`, `mes_*`, `colonia_hecho`, `alcaldia_hecho`) y conversión segura de pseudonulos (`'NA'`) a `NULL` o etiquetas canónicas.

### Pasos de carga preliminar
1. Descargar `victimasFGJ_2023.csv` dentro de la carpeta `data/`.
2. Crear la base de datos: `psql -U postgres -c "CREATE DATABASE proyecto_fgj;"`
3. Cargar la capa cruda: `psql -U postgres -d proyecto_fgj -f sql/01_staging_load.sql`
4. Ejecutar el EDA: `psql -U postgres -d proyecto_fgj -f sql/02_eda_queries.sql -o docs/resultados_eda.txt`
5. Ejecutar la limpieza: `psql -U postgres -d proyecto_fgj -f sql/03_cleaning.sql`

### Resultados del Análisis Exploratorio (`docs/resultados_eda.txt`)

#### 2.1 Atributos con valores únicos
Ninguna columna individual alcanza el total de **254,940** registros (ni siquiera la combinación de fecha/hora/delito/latitud, que arroja **242,396** combinaciones distintas). Las mayores cardinalidades individuales corresponden a `colonia_catalogo` (**1,421**), `fecha_inicio` (**365** días del año) y `delito` (**286**), lo que justifica la creación de la llave primaria subrogada `registro_id`.

#### 2.2 Rango de fechas
* `fecha_inicio`: del **`2023-01-01`** al **`2023-12-31`** (cobertura completa del año calendario 2023).
* `fecha_hecho`: del **`1957-12-01`** al **`2023-12-31`** (evidencia delitos históricos denunciados años o décadas después de su ocurrencia).

#### 2.3 Estadísticas numéricas

| Variable | Mínimo | Máximo | Promedio | Registros válidos |
| :--- | ---: | ---: | ---: | ---: |
| `edad` | 0 | 105 | 38.89 *(mediana: 37)* | 176,538 |
| `latitud` | 19.126403 | 19.579410 | 19.382710 | 239,401 |
| `longitud` | -99.341338 | -98.947737 | -99.136417 | 239,401 |
| `anio_hecho` | 1957 | 2023 | 2022.82 | 254,917 |

#### 2.4 Duplicados categóricos y registros repetidos
* En `colonia_hecho` se detectó duplicidad por capitalización en `GUADALUPITA` (`{Guadalupita, GUADALUPITA}`), resuelta al homologar con `UPPER(TRIM(...))`.
* Se identificaron **1,703 grupos** con **2,173 filas adicionales** idénticas en sus 22 atributos. **Decisión técnica:** se conservan porque cada fila representa una víctima individual y el conjunto no publica un folio de carpeta; múltiples víctimas de un mismo incidente (por ejemplo, personas morales o víctimas sin edad registrada en un mismo hecho) comparten legítimamente los 22 campos.

#### 2.5 Columnas redundantes
* `discrepancias_anio_inicio = 0` y `discrepancias_anio_hecho = 0`: confirma que `anio_inicio`, `mes_inicio`, `anio_hecho` y `mes_hecho` son 100% derivables de `fecha_inicio` y `fecha_hecho`, por lo que se eliminan en el esquema normalizado.
* Se detectaron **97,482 diferencias** entre `alcaldia_hecho` y `alcaldia_catalogo` (debidas principalmente a la ausencia de acentos en el campo crudo —como `CUAUHTEMOC` vs. `Cuauhtémoc`— y a 4,471 casos con catálogo `NA`) y **127,202 diferencias** entre `colonia_hecho` y `colonia_catalogo`. En limpieza se prioriza el catálogo oficial y solo se recurre al campo crudo como respaldo cuando el catálogo es `NA`.

#### 2.6 Distribución categórica

**Categorías de delito (16 categorías; Top 5 concentran el 96.65%):**

| Categoría de delito | Registros | Porcentaje |
| :--- | ---: | ---: |
| DELITO DE BAJO IMPACTO | 222,042 | 87.10% |
| ROBO A TRANSEÚNTE EN VÍA PÚBLICA CON Y SIN VIOLENCIA | 9,474 | 3.72% |
| ROBO DE VEHÍCULO CON Y SIN VIOLENCIA | 6,813 | 2.67% |
| HECHO NO DELICTIVO | 5,205 | 2.04% |
| VIOLACIÓN | 2,873 | 1.13% |
| ROBO A NEGOCIO CON VIOLENCIA | 2,208 | 0.87% |
| ROBO A PASAJERO A BORDO DEL METRO CON Y SIN VIOLENCIA | 1,484 | 0.58% |
| HOMICIDIO DOLOSO | 1,178 | 0.46% |
| ROBO A REPARTIDOR CON Y SIN VIOLENCIA | 1,145 | 0.45% |
| LESIONES DOLOSAS POR DISPARO DE ARMA DE FUEGO | 900 | 0.35% |
| ROBO A PASAJERO A BORDO DE MICROBÚS CON Y SIN VIOLENCIA | 739 | 0.29% |
| ROBO A CASA HABITACIÓN CON VIOLENCIA | 319 | 0.13% |
| ROBO A CUENTAHABIENTE SALIENDO DEL CAJERO CON VIOLENCIA | 216 | 0.08% |
| ROBO A PASAJERO A BORDO DE TAXI CON VIOLENCIA | 211 | 0.08% |
| ROBO A TRANSPORTISTA CON Y SIN VIOLENCIA | 71 | 0.03% |
| SECUESTRO | 62 | 0.02% |

*(A nivel específico de los 286 delitos, los más frecuentes son **Violencia Familiar** con 40,210 registros [15.77%], **Fraude** con 24,778 [9.72%] y **Amenazas** con 20,628 [8.09%]).*

**Sexo y tipo de persona:**

| Sexo | Tipo de persona | Registros | % del total |
| :--- | :--- | ---: | ---: |
| Femenino | FISICA | 109,851 | 43.09% |
| Masculino | FISICA | 107,447 | 42.15% |
| NA | MORAL | 37,019 | 14.52% |
| NA | NA | 623 | 0.24% |

*(Entre las 217,298 personas físicas, la distribución es equilibrada: 50.55% mujeres y 49.45% hombres).*

* **Calidad jurídica:** `DENUNCIANTE Y VICTIMA` (178,054 — 69.84%), `OFENDIDO` (35,567 — 13.95%), `VICTIMA` (25,652 — 10.06%), `LESIONADO` (9,472 — 3.72%) y `CADAVER` (6,195 — 2.43%).
* **Competencia:** `FUERO COMUN` (246,739 — 96.78%), `HECHO NO DELICTIVO` (5,205 — 2.04%) e `INCOMPETENCIA` (2,996 — 1.18%).
* **Alcaldías principales (`alcaldia_catalogo`):** Iztapalapa (34,553 — 13.55%), Cuauhtémoc (34,324 — 13.46%), Gustavo A. Madero (24,373 — 9.56%), Benito Juárez (17,858 — 7.00%) y Coyoacán (17,184 — 6.74%). Las tres primeras concentran el **36.58%** del total de víctimas.

#### 2.7 Valores nulos y pseudonulos (`NA`, vacío, `SE DESCONOCE`)

| Columna | Faltantes | % Faltante | Observación |
| :--- | ---: | ---: | :--- |
| `edad` | 78,402 | 30.75% | 37,019 son personas morales (no aplica), 604 `tipo_persona = NA` y 40,779 personas físicas sin edad capturada. |
| `sexo` | 37,642 | 14.77% | Coincide exactamente con personas morales (37,019) + `tipo_persona = NA` (623). |
| `colonia_catalogo` | 18,708 | 7.34% | Mayor que `colonia_hecho` por colonias no homologadas o hechos fuera de CDMX. |
| `latitud` / `longitud` | 15,539 | 6.10% | Siempre faltan en par; representan hechos sin georreferenciación. |
| `colonia_hecho` | 15,536 | 6.09% | Captura manual faltante. |
| `alcaldia_catalogo` | 4,471 | 1.75% | Se respalda con `alcaldia_hecho` / `municipio_hecho` en limpieza. |
| `municipio_hecho` / `alcaldia_hecho` | 884 / 857 | 0.35% / 0.34% | — |
| `tipo_persona` | 623 | 0.24% | — |
| `fecha_hecho`, `hora_hecho`, `mes_hecho`, `anio_hecho` | 23 | 0.01% | Casos donde se desconoce la fecha exacta del incidente. |
| `delito`, `categoria_delito`, `calidad_juridica`, `competencia`, `fecha_inicio`, `hora_inicio`, `mes_inicio`, `anio_inicio` | 0 | 0.00% | Completitud del 100%. |

#### 2.8 Inconsistencias lógicas detectadas
* Hechos posteriores a la fecha de denuncia (`fecha_hecho > fecha_inicio`): **0**
* Edades fuera del rango `[0, 120]`: **0**
* Personas morales con edad registrada: **0**
* Coordenadas fuera del polígono de CDMX: **0**
* Fechas de hecho anteriores a 1920: **0**
* **Conclusión del diagnóstico:** El archivo publicado por la FGJCDMX posee buena higiene en rangos numéricos y cronológicos, pero presenta desnormalización severa (columnas derivadas y catálogos repetidos), cadenas `'NA'` en campos numéricos/fecha y alta discrepancia entre captura cruda y catálogos geográficos, todos ellos corregidos mediante `03_cleaning.sql` y la migración a 4FN.

---

## 3. Normalización hasta Cuarta Forma Normal (4FN)

### 3.1 Descomposición intuitiva en 8 entidades
1. `categorias_delito`: Clasificación agregada del ilícito (ej. `DELITO DE BAJO IMPACTO`, `ROBO DE VEHÍCULO CON Y SIN VIOLENCIA`).
2. `delitos`: Catálogo de delitos específicos vinculados a su categoría.
3. `competencias`: Fuero o jurisdicción legal (`FUERO COMUN`, `HECHO NO DELICTIVO`, `INCOMPETENCIA`).
4. `territorios`: Demarcaciones territoriales (alcaldías de la CDMX y registros foráneos/no especificados) con indicador booleano `es_cdmx`.
5. `colonias`: Colonias únicas dentro de cada territorio (incluye `'NO ESPECIFICADA'` por territorio para evitar dependencias transitivas cuando falta colonia).
6. `tipos_persona`: Naturaleza jurídica (`FISICA`, `MORAL`, `NO ESPECIFICADO`).
7. `calidades_juridicas`: Rol procesal de la persona en la carpeta.
8. `registros_victimas`: Tabla de hechos con marcas temporales, coordenadas y perfil individual (`sexo`, `edad`), referenciando únicamente las 5 llaves foráneas mínimas.

### 3.2 Diagrama Entidad-Relación (4FN)

```mermaid
erDiagram
    categorias_delito ||--o{ delitos : "clasifica"
    delitos ||--o{ registros_victimas : "tipifica"
    competencias ||--o{ registros_victimas : "determina_fuero"
    territorios ||--o{ colonias : "contiene"
    colonias ||--o{ registros_victimas : "ubica"
    tipos_persona ||--o{ registros_victimas : "caracteriza"
    calidades_juridicas ||--o{ registros_victimas : "define_rol"

    categorias_delito {
        int categoria_id PK
        varchar nombre_categoria UK
    }
    delitos {
        int delito_id PK
        varchar nombre_delito UK
        int categoria_id FK
    }
    competencias {
        int competencia_id PK
        varchar nombre_competencia UK
    }
    territorios {
        int territorio_id PK
        varchar nombre_territorio UK
        boolean es_cdmx
    }
    colonias {
        int colonia_id PK
        varchar nombre_colonia UK
        int territorio_id FK
    }
    tipos_persona {
        int tipo_persona_id PK
        varchar nombre_tipo UK
    }
    calidades_juridicas {
        int calidad_id PK
        varchar nombre_calidad UK
    }
    registros_victimas {
        bigint registro_id PK
        date fecha_inicio
        time hora_inicio
        date fecha_hecho
        time hora_hecho
        varchar sexo
        smallint edad
        numeric latitud
        numeric longitud
        int delito_id FK
        int competencia_id FK
        int colonia_id FK
        int tipo_persona_id FK
        int calidad_id FK
    }
```

### 3.3 Dependencias Funcionales (DF) y Multivaluadas (DMV) no triviales

**Dependencias Funcionales (DF) no triviales:**
1. `fecha_inicio → {anio_inicio, mes_inicio}` *(redundancia derivada eliminada)*
2. `fecha_hecho → {anio_hecho, mes_hecho}` *(redundancia derivada eliminada)*
3. `delito_id → {nombre_delito, categoria_id}`
4. `categoria_id → nombre_categoria`
5. `colonia_id → {nombre_colonia, territorio_id}` *(un nombre de colonia como `CENTRO` se repite en múltiples alcaldías; la llave candidata natural es el par compuesto `(nombre_colonia, territorio_id)`)*
6. `territorio_id → {nombre_territorio, es_cdmx}`
7. `competencia_id → nombre_competencia`
8. `tipo_persona_id → nombre_tipo`
9. `calidad_id → nombre_calidad`
10. `registro_id → {fecha_inicio, hora_inicio, fecha_hecho, hora_hecho, sexo, edad, latitud, longitud, delito_id, competencia_id, colonia_id, tipo_persona_id, calidad_id}`

**Dependencias Multivaluadas (DMV) no triviales detectadas en el esquema plano:**
* `territorio ↠ colonia | delito`: Un territorio contiene un conjunto fijo de colonias independiente del conjunto de delitos que se denuncian en él.
* `delito ↠ competencia | calidad_juridica`: Al analizar tipificaciones fuera del nivel de evento, un delito puede asociarse a múltiples competencias y múltiples calidades jurídicas de forma independiente.

### 3.4 Justificación paso a paso hasta 4FN
1. **Primera Forma Normal (1FN):** Se garantizan valores atómicos y tipados (`DATE`, `TIME`, `SMALLINT`, `NUMERIC`), se elimina toda columna derivada redundante (`anio_*`, `mes_*`) y duplicación de captura cruda (`colonia_hecho`, `alcaldia_hecho`), y se asigna llave primaria (`registro_id`).
2. **Segunda Forma Normal (2FN):** Todas las tablas poseen llaves primarias simples (`IDENTITY`). En las tablas con llaves candidatas compuestas —`colonias(nombre_colonia, territorio_id)` y `delitos(nombre_delito, categoria_id)`— no existen atributos no primos dependientes solo de una parte de la llave; no hay dependencias parciales.
3. **Tercera Forma Normal (3FN) y FNBC:** Se eliminan todas las dependencias transitivas extrayendo los catálogos jerárquicos:
   * `registro_id → delito_id → categoria_id → nombre_categoria` se divide en `registros_victimas`, `delitos` y `categorias_delito`.
   * `registro_id → colonia_id → territorio_id → (nombre_territorio, es_cdmx)` se divide en `registros_victimas`, `colonias` y `territorios`. Crucialmente, `registros_victimas` **no almacena `territorio_id` ni `categoria_id`**.
   * En las 8 tablas resultantes, para toda DF no trivial `X → Y`, `X` es superllave (cumple **FNBC**).
4. **Cuarta Forma Normal (4FN):** Al separar todas las dimensiones independientes en sus propios catálogos y mantener el grano atómico de un evento-víctima en `registros_victimas`, ninguna tabla mezcla dos o más hechos multivaluados independientes sobre un determinante no llave. Todas las tablas cumplen FNBC y están libres de DMV no triviales sin superllave, satisfaciendo formalmente **4FN**.

### 3.5 Scripts DDL/ETL y validación de carga
* `sql/04_schema_4nf.sql`: Define el esquema `prod`, las 8 tablas normalizadas con llaves primarias `IDENTITY`, 7 llaves foráneas (`ON UPDATE CASCADE / ON DELETE RESTRICT`), restricciones `CHECK` (rango de edad, sexo permitido, coherencia temporal y coordenadas de México) y 6 índices B-Tree.
* `sql/05_load_normalized.sql`: Migra los registros desde `staging.stg_victimas_clean` dentro de una transacción atómica (`BEGIN ... COMMIT`) en orden topológico (catálogos raíz → catálogos jerárquicos → `registros_victimas`).

| Capa / Tabla en `prod` | Nivel | Registros |
| :--- | :--- | ---: |
| `staging.stg_victimas_raw` (CSV original) | Staging | 254,940 |
| `staging.stg_victimas_clean` (post-limpieza) | Staging | 254,940 |
| `prod.categorias_delito` | 1 · Catálogo raíz | 16 |
| `prod.competencias` | 1 · Catálogo raíz | 3 |
| `prod.territorios` | 1 · Catálogo raíz | 24 |
| `prod.tipos_persona` | 1 · Catálogo raíz | 3 |
| `prod.calidades_juridicas` | 1 · Catálogo raíz | 5 |
| `prod.delitos` | 2 · Catálogo jerárquico | 286 |
| `prod.colonias` | 2 · Catálogo jerárquico | 1,886 |
| `prod.registros_victimas` | 3 · Tabla de hechos 4FN | **254,940** |

---

## 4. Análisis de Resultados Avanzado

Las siguientes cinco consultas se ejecutaron sobre el esquema normalizado en 4FN (`prod`) mediante `sql/06_analysis_queries.sql`, generando atributos enriquecidos y empleando filtros, agrupamientos, agregaciones y funciones de ventana (`LAG`, `AVG() OVER`, `SUM() OVER`, `DENSE_RANK`, `RANK`).

### 4.1 Evolución mensual de víctimas y tendencia de alto impacto

| Mes | Total víctimas | Alto impacto* | % Alto impacto | Variación MoM (%) | Promedio móvil (3m) | Acumulado anual |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2023-01 | 20,182 | 2,685 | 13.30% | — | 20,182.0 | 20,182 |
| 2023-02 | 20,316 | 2,653 | 13.06% | +0.66% | 20,249.0 | 40,498 |
| 2023-03 | 23,865 | 2,801 | 11.74% | +17.47% | 21,454.3 | 64,363 |
| 2023-04 | 21,280 | 2,634 | 12.38% | -10.83% | 21,820.3 | 85,643 |
| 2023-05 | 22,274 | 2,856 | 12.82% | +4.67% | 22,473.0 | 107,917 |
| 2023-06 | 22,461 | 2,649 | 11.79% | +0.84% | 22,005.0 | 130,378 |
| 2023-07 | 21,244 | 2,557 | 12.04% | -5.42% | 21,993.0 | 151,622 |
| 2023-08 | 21,627 | 2,626 | 12.14% | +1.80% | 21,777.3 | 173,249 |
| 2023-09 | 20,876 | 2,457 | 11.77% | -3.47% | 21,249.0 | 194,125 |
| 2023-10 | 22,041 | 3,099 | 14.06% | +5.58% | 21,514.7 | 216,166 |
| 2023-11 | 20,165 | 2,938 | 14.57% | -8.51% | 21,027.3 | 236,331 |
| 2023-12 | 18,609 | 2,943 | 15.81% | -7.72% | 20,271.7 | 254,940 |

*\*Definido en la consulta como todo registro distinto a `DELITO DE BAJO IMPACTO` (32,898 casos en el año, 12.90% del total).*

**Hallazgos clave:**
* El volumen total cerró en **254,940 víctimas**, con pico en **marzo (23,865 casos, +17.47% MoM)** y mínimo en **diciembre (18,609 casos)**.
* Pese a la caída del volumen general hacia el cierre del año (el promedio móvil de 3 meses descendió de 22,473.0 en mayo a 20,271.7 en diciembre), los **registros fuera de bajo impacto repuntaron en el cuarto trimestre**, alcanzando su pico absoluto en **octubre (3,099)** y su mayor peso relativo en **diciembre (15.81%)**.

### 4.2 Concentración territorial: Top 3 colonias por alcaldía de la CDMX

*(Alcaldías ordenadas de mayor a menor volumen total de víctimas en 2023).*

| Alcaldía | #1 Colonia (Víctimas, % alcaldía) | #2 Colonia (Víctimas, % alcaldía) | #3 Colonia (Víctimas, % alcaldía) |
| :--- | :--- | :--- | :--- |
| **Iztapalapa** | Central de Abasto (1,120 — 3.24%) | Chinampac de Juárez (1,098 — 3.18%) | Pueblo Santa Martha Acatitla (884 — 2.56%) |
| **Cuauhtémoc** | Centro (7,137 — 20.79%) | Doctores (4,540 — 13.23%) | Roma Norte (2,908 — 8.47%) |
| **Gustavo A. Madero** | San Felipe de Jesús (818 — 3.35%) | Guadalupe Tepeyac (817 — 3.35%) | Magdalena de las Salinas (681 — 2.79%) |
| **Benito Juárez** | Narvarte Poniente (1,202 — 6.73%) | Del Valle Sur (1,124 — 6.29%) | Santa Cruz Atoyac (1,071 — 6.00%) |
| **Coyoacán** | Pedregal de Santo Domingo (1,722 — 10.02%) | Ajusco (1,096 — 6.38%) | Pedregal de Santa Úrsula (974 — 5.67%) |
| **Álvaro Obregón** | Jardines del Pedregal (766 — 4.71%) | Merced Gómez (396 — 2.44%) | Pueblo San Bartolo Ameyalco (395 — 2.43%) |
| **Tlalpan** | Pueblo San Miguel Topilejo (703 — 4.60%) | Pueblo San Pedro Mártir (423 — 2.77%) | Lomas de Padierna (420 — 2.75%) |
| **Miguel Hidalgo** | Tacuba (689 — 4.73%) | Polanco V Sección (667 — 4.58%) | Granada (664 — 4.56%) |
| **Venustiano Carranza** | Jardín Balbuena (1,499 — 10.74%) | Moctezuma 2a. Sección (1,253 — 8.98%) | Zona Centro (952 — 6.82%) |
| **Iztacalco** | Agrícola Oriental (2,110 — 19.01%) | Agrícola Pantitlán (1,606 — 14.47%) | Granjas México (1,502 — 13.53%) |
| **Azcapotzalco** | El Rosario (784 — 7.28%) | Industrial Vallejo (456 — 4.23%) | Centro de Azcapotzalco (434 — 4.03%) |
| **Xochimilco** | Pueblo San Mateo Xalpa (482 — 5.68%) | San Lorenzo La Cebada (392 — 4.62%) | Barrio Xaltocan (390 — 4.59%) |
| **Tláhuac** | Del Mar (517 — 6.31%) | Miguel Hidalgo (487 — 5.95%) | La Conchita Zapotitlán (464 — 5.67%) |
| **La Magdalena Contreras** | San Jerónimo Lídice (521 — 9.82%) | Pueblo San Nicolás Totolapan (498 — 9.39%) | Pueblo San Bernabé Ocotepec (289 — 5.45%) |
| **Cuajimalpa de Morelos** | Cuajimalpa (638 — 13.78%) | Santa Fe Cuajimalpa (616 — 13.30%) | Bosques de las Lomas (350 — 7.56%) |
| **Milpa Alta** | Pueblo San Salvador Cuauhtenco (177 — 7.00%) | Barrio Cruztitla (171 — 6.76%) | Barrio Xochitepetl (160 — 6.33%) |

**Hallazgos clave:**
* **Hiperconcentración vs. dispersión:** En **Iztacalco** y **Cuauhtémoc**, solo 3 colonias agrupan casi la mitad de todas las víctimas de la alcaldía (**47.01%** y **42.49%**, respectivamente; la colonia Centro registra por sí sola 7,137 casos).
* En cambio, **Iztapalapa** y **Gustavo A. Madero** encabezan el volumen total de la ciudad con una incidencia muy dispersa: su colonia #1 apenas aporta **3.24%** y **3.35%**. Operativamente, esto distingue zonas donde conviene focalizar cuadrantes específicos frente a demarcaciones que demandan cobertura territorial amplia.

### 4.3 Rezago entre ocurrencia del hecho y denuncia formal

| Categoría delictiva | Casos con fecha | Promedio (días) | Mediana (días) | % Denuncia ≤ 24h | Ranking rezago |
| :--- | ---: | ---: | ---: | ---: | :---: |
| Violación | 2,873 | 633.1 | 7 | 34.88% | 1 |
| Delito de bajo impacto | 222,024 | 67.3 | 2 | 46.57% | 2 |
| Robo a pasajero a bordo del Metro | 1,484 | 12.6 | 2 | 44.88% | 2 |
| Robo a cuentahabiente saliendo del cajero c/v | 216 | 27.1 | 1 | 62.50% | 4 |
| Robo de vehículo con y sin violencia | 6,811 | 15.9 | 1 | 65.50% | 4 |
| Robo a pasajero a bordo de microbús | 739 | 15.1 | 1 | 52.91% | 4 |
| Robo a negocio con violencia | 2,208 | 14.8 | 1 | 56.70% | 4 |
| Robo a transeúnte en vía pública | 9,474 | 14.3 | 1 | 67.50% | 4 |
| Robo a casa habitación con violencia | 319 | 13.9 | 1 | 72.10% | 4 |
| Robo a repartidor con y sin violencia | 1,145 | 11.1 | 1 | 57.03% | 4 |
| Robo a pasajero a bordo de taxi c/v | 211 | 5.6 | 1 | 64.93% | 4 |
| Hecho no delictivo | 5,204 | 29.9 | 0 | 84.47% | 12 |
| Homicidio doloso | 1,176 | 12.9 | 0 | 95.07% | 12 |
| Lesiones dolosas por disparo de arma de fuego | 900 | 2.2 | 0 | 91.56% | 12 |

**Hallazgos clave:**
* **Violación** lidera el rezago de denuncia: mediana de **7 días**, solo **34.88%** de registros en las primeras 24 horas y un promedio de **633.1 días** (elevado por hechos históricos denunciados años después).
* **Homicidio doloso** y **lesiones por arma de fuego** muestran mediana de **0 días** y tasas de registro en 24h superiores al **91%–95%** por la activación inmediata de cuerpos policiales y servicios de emergencia.
* Los robos patrimoniales de alto impacto presentan mediana de **1 día** (56%–72% en 24h), salvo el **robo en el Metro** (mediana de 2 días y 44.88% en 24h).

### 4.4 Brecha demográfica por categoría delictiva, sexo y grupo etario

*(Extracto de los segmentos con mayor volumen y brechas más pronunciadas en personas físicas; la tabla completa de 145 filas se encuentra en `docs/resultados_analisis.txt`).*

| Categoría delictiva | Grupo etario | Femenino (víctimas) | % Femenino | Masculino (víctimas) | % Masculino |
| :--- | :--- | ---: | ---: | ---: | ---: |
| **Delito de bajo impacto** | 18–29 Jóvenes | 19,063 | 57.41% | 14,144 | 42.59% |
| **Delito de bajo impacto** | 30–44 Adultos jóvenes | 28,905 | 54.80% | 23,841 | 45.20% |
| **Violación** | 00–17 Menores | 1,054 | **87.25%** | 154 | 12.75% |
| **Violación** | 18–29 Jóvenes | 795 | **88.83%** | 100 | 11.17% |
| **Violación** | 30–44 Adultos jóvenes | 406 | **91.65%** | 37 | 8.35% |
| **Homicidio doloso** | 18–29 Jóvenes | 48 | 13.95% | 296 | **86.05%** |
| **Homicidio doloso** | 30–44 Adultos jóvenes | 54 | 11.46% | 417 | **88.54%** |
| **Lesiones por arma de fuego** | 18–29 Jóvenes | 28 | 10.18% | 247 | **89.82%** |
| **Lesiones por arma de fuego** | 30–44 Adultos jóvenes | 18 | 6.12% | 276 | **93.88%** |
| **Robo a transeúnte vía pública** | 18–29 Jóvenes | 1,022 | 38.82% | 1,611 | 61.18% |
| **Robo a transeúnte vía pública** | 30–44 Adultos jóvenes | 1,103 | 38.67% | 1,749 | 61.33% |
| **Robo de vehículo** | 18–29 Jóvenes | 176 | 11.28% | 1,384 | **88.72%** |
| **Robo de vehículo** | 30–44 Adultos jóvenes | 458 | 21.17% | 1,705 | **78.83%** |
| **Robo a repartidor** | 18–29 Jóvenes | 3 | 3.26% | 89 | **96.74%** |

**Hallazgos clave:**
* Las **mujeres** concentran entre **87.25% y 91.65%** de las víctimas de **violación** —con el pico absoluto en menores de 0 a 17 años (**1,054 víctimas**)— y son mayoría en todos los rangos etarios de **delitos de bajo impacto** (donde predomina violencia familiar).
* Los **hombres de 18 a 44 años** concentran la violencia letal y armada (**86%–88.5%** en homicidio doloso y hasta **93.88%** en lesiones por disparo), así como robos de vehículo (**78.8%–88.7%**) y a repartidores (**>93%**).

### 4.5 Distribución horaria y severidad: entre semana vs. fin de semana

| Tipo de día | Franja horaria | Incidentes | Alto impacto | % en tipo de día | Tasa alto impacto (%) |
| :--- | :--- | ---: | ---: | ---: | ---: |
| **Entre semana** | 1. Madrugada (00–06) | 24,820 | 3,300 | 13.05% | 13.30% |
| **Entre semana** | 2. Mañana (06–12) | 56,456 | 6,003 | 29.68% | 10.63% |
| **Entre semana** | 3. Tarde (12–18) | 69,456 | 7,436 | 36.51% | 10.71% |
| **Entre semana** | 4. Noche (18–24) | 39,504 | 7,129 | 20.77% | **18.05%** |
| **Fin de semana** | 1. Madrugada (00–06) | 11,608 | 1,957 | 17.95% | **16.86%** |
| **Fin de semana** | 2. Mañana (06–12) | 17,031 | 2,109 | 26.33% | 12.38% |
| **Fin de semana** | 3. Tarde (12–18) | 20,244 | 2,307 | 31.30% | 11.40% |
| **Fin de semana** | 4. Noche (18–24) | 15,798 | 2,652 | 24.42% | **16.79%** |

**Hallazgos clave:**
* **Volumen vs. gravedad:** La **tarde (12:00–18:00)** concentra el mayor volumen total de incidentes tanto entre semana (**36.51%**) como en fin de semana (**31.30%**), pero con las tasas de alto impacto más bajas (~10.7%–11.4%).
* **Severidad nocturna:** La proporción de delitos graves se dispara por la noche: entre semana la **noche (18:00–24:00)** alcanza el máximo anual de severidad (**18.05%**), mientras que en fin de semana los incidentes se desplazan hacia la **noche (24.42%) y la madrugada (17.95%)**, ambas rondando el **17%** de alto impacto.

---

## 5. API REST CRUD con FastAPI y Guía de Replicación

La carpeta `api/` implementa una API REST en **FastAPI** con **SQLAlchemy** y **Pydantic** conectada directamente al esquema `prod`, exponiendo operaciones CRUD sobre las tablas normalizadas y manejando violaciones de integridad referencial o unicidad mediante respuestas HTTP `409 Conflict`.

### 5.1 Replicación del pipeline SQL (PostgreSQL)

```bash
# 1. Descargar el CSV oficial
mkdir -p data
curl -L [https://archivo.datos.cdmx.gob.mx/FGJ/victimas/victimasFGJ_2023.csv](https://archivo.datos.cdmx.gob.mx/FGJ/victimas/victimasFGJ_2023.csv) -o data/victimasFGJ_2023.csv

# 2. Crear la base de datos y ejecutar los 6 scripts en orden
psql -U postgres -c "CREATE DATABASE proyecto_fgj;"
psql -U postgres -d proyecto_fgj -f sql/01_staging_load.sql
psql -U postgres -d proyecto_fgj -f sql/02_eda_queries.sql -o docs/resultados_eda.txt
psql -U postgres -d proyecto_fgj -f sql/03_cleaning.sql
psql -U postgres -d proyecto_fgj -f sql/04_schema_4nf.sql
psql -U postgres -d proyecto_fgj -f sql/05_load_normalized.sql
psql -U postgres -d proyecto_fgj -f sql/06_analysis_queries.sql -o docs/resultados_analisis.txt
```

### 5.2 Configuración del entorno Python y ejecución de FastAPI

**Windows (PowerShell):**
```powershell
cd api
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
$env:DATABASE_URL="postgresql+psycopg://postgres:TU_CONTRASENA@localhost:5432/proyecto_fgj"
python -m uvicorn main:app --reload
```

**macOS / Linux:**
```bash
cd api
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
export DATABASE_URL="postgresql+psycopg://postgres:TU_CONTRASENA@localhost:5432/proyecto_fgj"
python -m uvicorn main:app --reload
```

### 5.3 Endpoints y consumo de la API

* **Documentación interactiva (Swagger UI):** `http://127.0.0.1:8000/docs`

| Recurso | Métodos HTTP | Descripción / Filtros |
| :--- | :---: | :--- |
| `/victimas` | `GET`, `POST`, `PUT`, `DELETE` | CRUD completo con paginación (`skip`, `limit`) y filtros `delito_id`, `colonia_id`, `sexo`. |
| `/categorias-delito` | `GET`, `POST`, `PUT`, `DELETE` | CRUD completo sobre el catálogo de categorías delictivas. |
| `/delitos` | `GET`, `POST`, `PUT`, `DELETE` | CRUD completo con filtro opcional por `categoria_id`. |
| `/territorios` | `GET`, `POST`, `PUT`, `DELETE` | CRUD completo con filtro opcional booleano `es_cdmx`. |
| `/colonias` | `GET`, `POST`, `PUT`, `DELETE` | CRUD completo con filtro opcional por `territorio_id`. |
| `/competencias`, `/tipos-persona`, `/calidades-juridicas` | `GET`, `POST` | Consulta y alta de catálogos auxiliares de dominio. |

**Ejemplos rápidos con `curl`:**
```bash
# Lectura paginada de víctimas
curl "[http://127.0.0.1:8000/victimas?limit=5](http://127.0.0.1:8000/victimas?limit=5)"

# Creación de una categoría de prueba
curl -X POST "[http://127.0.0.1:8000/categorias-delito](http://127.0.0.1:8000/categorias-delito)" \
  -H "Content-Type: application/json" \
  -d '{"nombre_categoria": "PRUEBA_API"}'
```
