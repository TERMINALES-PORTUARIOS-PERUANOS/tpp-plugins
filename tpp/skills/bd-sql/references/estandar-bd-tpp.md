# Estándar de Base de Datos — Terminales Portuarios Peruanos (marzo 2023)

Transcripción/distillado del documento oficial `Estandart_BD_TPP.pdf` (aportado por el usuario) para que Copilot pueda aplicarlo al generar entidades, repositorios/mappers, scripts DDL y consultas. Ante cualquier duda o cambio futuro del estándar oficial, ese PDF es la fuente de verdad; este archivo es su traducción operativa para el código.

> Motor de referencia: **SQL Server**. Si el proyecto usa otro motor (PostgreSQL, MySQL, Oracle — ver `docs/project-config.md` sección 5), aplica el mismo espíritu de nomenclatura (prefijos, sufijos, mayúsculas en tablas) adaptando los tipos de dato al motor elegido; anótalo explícitamente en el proyecto si hay una divergencia.

## 1. Bases de datos

Prefijo `BD_` + nombre de la empresa/grupo/particularidad. Ej.: `BD_TPP`, `BD_GrupoTPPReporte`.

## 2. Grupos lógicos (filegroups)

`GRP_` + 3 letras de área/departamento (+ opcional `_` + agrupación de un documento). Ej.: `GRP_MGE` (Genérico), `GRP_DOC` (Documentario), `GRP_OPE` (Operaciones), `GRP_SEG` (Seguridad). Nunca usar el filegroup `PRIMARY` por defecto para tablas de negocio.

## 3. Diagramas

`DGR_` + 3 letras del sistema/subsistema + `_` + nombre descriptivo. Ej.: `DGR_OPE_Recepcion`.

## 4. Tablas — regla central

```
TBL_<AREA>_<Nombre>
```

- `<AREA>`: 3 letras del área que origina/usa mayoritariamente los datos (`MGE` = Maestro Genérico, cuando la tabla es transversal a varias áreas o no tiene un área específica; `OPE`, `DOC`, `SEG`, `LOG`, `FAC`, etc. según el dominio).
- `<Nombre>`: en **singular**, PascalCase, relacionado con el dato que almacena.
- Tablas de un mismo documento que se agrupan (cabecera/detalle) usan una abreviatura de 3 letras extra después del área: `TBL_OPE_ControlRecepcion` (cabecera), `TBL_OPE_ControlRecepcionDetalle`, `TBL_OPE_ControlRecepcionCaja`.

Ejemplos: `TBL_MGE_Persona`, `TBL_MGE_Pais`, `TBL_LOG_Almacen`, `TBL_SEG_UsuarioGrupo`, `TBL_SEG_AuditoriaAcceso`.

## 5. Tipos de datos definidos por el usuario (TDDU)

Prefijo `TDDU_` + descripción, basados en tipos nativos de SQL Server. Tabla completa (usar el tipo definido cuando exista uno que calce; si no, usar el tipo nativo de SQL Server más cercano):

| TDDU | Tipo SQL | length | precision | scale | Null |
|---|---|---|---|---|---|
| TDDU_Duplicacion | bigint | 8 | 19 | 0 | NO |
| TDDU_Eliminado | bigint | 8 | 19 | 0 | NO |
| TDDU_IDBig | bigint | 8 | 19 | 0 | NO |
| TDDU_IDBigLibre | bigint | 8 | 19 | 0 | SI |
| TDDU_IDBigNotNull | bigint | 8 | 19 | 0 | NO |
| TDDU_Inactivo | bit | 1 | 1 | 0 | NO |
| TDDU_Activo | bit | 1 | 1 | 0 | NO |
| TDDU_Anio | char | 4 | 0 | 0 | NO |
| TDDU_Codigo5 | char | 5 | 0 | 0 | NO |
| TDDU_Codigo10 | char | 10 | 0 | 0 | NO |
| TDDU_NombreSigla | char | 4 | 0 | 0 | NO |
| TDDU_TipoDato | char | 1 | 0 | 0 | NO |
| TDDU_FechaOpcional | datetime | 8 | 23 | 3 | SI |
| TDDU_FechaObligatoria | datetime | 8 | 23 | 3 | NO |
| TDDU_FechaActualizador | datetime | 8 | 23 | 3 | SI |
| TDDU_FechaCreador | datetime | 8 | 23 | 3 | NO |
| TDDU_Bulto | decimal | 9 | 18 | 4 | NO |
| TDDU_Decimal2 | decimal | 9 | 18 | 2 | NO |
| TDDU_Peso | decimal | 9 | 18 | 3 | NO |
| TDDU_Porcentual | decimal | 5 | 9 | 2 | NO |
| TDDU_Volumen | decimal | 9 | 18 | 4 | NO |
| TDDU_IDNotNull | int | 4 | 10 | 0 | NO |
| TDDU_EnteroPositivo | int | 4 | 10 | 0 | NO |
| TDDU_ID | int | 4 | 10 | 0 | NO |
| TDDU_IDLibre | int | 4 | 10 | 0 | SI |
| TDDU_Monto | money | 8 | 19 | 4 | NO |
| TDDU_Small | smallint | 2 | 5 | 0 | NO |
| TDDU_EstadoRegistro | smallint | 2 | 5 | 0 | NO |
| TDDU_Texto | text | 16 | 0 | 0 | NO |
| TDDU_PermisoAcceso | tinyint | 1 | 3 | 0 | NO |
| TDDU_Tinyint | tinyint | 1 | 3 | 0 | NO |
| TDDU_UniqueID | uniqueidentifier | 16 | 0 | 0 | NO |
| TDDU_Imagen | varbinary | -1 | 0 | 0 | SI |
| TDDU_Varbinary | varbinary | -1 | 0 | 0 | SI |
| TDDU_Observacion | varchar | 1000 | 0 | 0 | NO |
| TDDU_Referencia | varchar | 100 | 0 | 0 | NO |
| TDDU_UsuarioActualizador | varchar | 30 | 0 | 0 | NO |
| TDDU_UsuarioCreador | varchar | 30 | 0 | 0 | NO |
| TDDU_TextoLargo | varchar | -1 (MAX) | 0 | 0 | NO |
| TDDU_Telefono | varchar | 30 | 0 | 0 | NO |
| TDDU_NombreApellido | varchar | 35 | 0 | 0 | NO |
| TDDU_NombreCorto | varchar | 10 | 0 | 0 | NO |
| TDDU_EstacionActualizador | varchar | 18 | 0 | 0 | NO |
| TDDU_EstacionCreador | varchar | 18 | 0 | 0 | NO |

## 6. Campos

### 6.1 Campos no clave

Prefijo `cp` + letra de tipo `x` + nombre del atributo en PascalCase (sin espacios):

| `x` | Categoría de dato |
|---|---|
| `n` | numérico, moneda, decimal, bit |
| `c` | varchar, char, text (string) |
| `d` | datetime, date, time |
| `i` | imágenes |
| `o` | objetos |

Ejemplos: `cpnCantidadDetalleCaja`, `cpcDescripcionTipoAlmacen`, `cpdFechaNacimiento`, `cpiTrabajador`.

No deben permitir `NULL` salvo excepción justificada (ver 6.3), y deben tener valor por defecto salvo excepción.

### 6.2 Campo identity / clave primaria

```
cpnID_<NombreTabla-sin-prefijo-TBL-ni-area>
```

Tipo `int` (identity); en tablas de **movimientos/transacciones** usar `bigint`. Nunca permite `NULL`.

Ejemplos: `TBL_LOG_TipoAlmacen` → `cpnID_TipoAlmacen`; `TBL_MGE_Pais` → `cpnID_Pais`; `TBL_FAC_VENVentaCab` → `cpnID_VENVentaCab`.

### 6.3 Excepciones a "no permitir NULL"

- Campo fecha, si al crear el registro el dato aún no aplica (según análisis).
- Campos foráneos opcionales, si al crear el registro el dato aún no se conoce (según análisis).

### 6.4 Tabla de referencia Null / Constraint / Default

| Tipo de campo | Null | Constraint | Default |
|---|---|---|---|
| Identity (PK) | NO | `> 0` | correlativo (identity) |
| FK obligatorio | NO | dato de referencia | si es necesario |
| FK opcional | SI | dato de referencia | si es necesario |
| String obligatorio | NO | `<> ''` | si es necesario |
| String opcional | NO (con default) | si es necesario | si es necesario |
| Numérico (usado en operaciones) | NO | si es necesario | `0` u otro |

### 6.5 Columnas de auditoría (obligatorias en toda tabla transaccional/maestra)

**Creación** — obligatorias, `NOT NULL`, sin permitir espacios en blanco:

| Columna | Tipo (TDDU) | Default sugerido |
|---|---|---|
| `cpcUsuarioCreador` | `TDDU_UsuarioCreador` (varchar 30) | `CURRENT_USER` (o el usuario de negocio autenticado, ver nota) |
| `cpdFechaCreacion` | `TDDU_FechaCreador` (datetime NOT NULL) | `CURRENT_TIMESTAMP` — se graba en el servidor de BD |
| `cpcEstacionCreador` | `TDDU_EstacionCreador` (varchar 18) | `HOST_NAME()` |

**Modificación** — `cpcUsuarioActualizador`/`cpcEstacionActualizador` son `NOT NULL` (permiten espacios), `cpdFechaActualizacion` (`TDDU_FechaActualizador`) permite `NULL` hasta la primera modificación.

> **Nota de implementación (no está en el PDF, es una decisión de la plantilla):** `CURRENT_USER`/`HOST_NAME()` identifican el login/host de la conexión SQL, que en una app con pool de conexiones suele ser una cuenta de servicio, no el usuario final. Por eso, en el backend Spring: **la aplicación setea explícitamente `cpcUsuarioCreador`/`cpcUsuarioActualizador` con el usuario de negocio autenticado** (extraído del token/sesión) antes de persistir; `cpdFechaCreacion`/`cpdFechaActualizacion` sí se delegan al default de la base de datos (columna `insertable=false` en JPA para creación, o gestionada por Hibernate con `@CreationTimestamp`/`@UpdateTimestamp` si el equipo prefiere que la aplicación las controle — decidir una sola vez por proyecto y dejarlo dicho en su README). Ver `AuditableEntity` en [`.github/instructions/database.instructions.md`](../.github/instructions/database.instructions.md).

## 7. Claves y restricciones

| Objeto | Prefijo | Patrón |
|---|---|---|
| Primary Key | `PK_` | `PK_<NombreTabla>` |
| Alternate Key | `AK_` | `AK_<CamposInvolucrados>` |
| Inversion Entry (índice no único) | `IE_` | `IE_<CamposInvolucrados>` |
| Foreign Key | `FK_` | `FK_<TablaOrigen>_<TablaDestino>` |
| Inversion Foreign Key | `IF_` | `IF_<TablaHija><TablaPadre>` |

Pueden usarse los nombres autogenerados por el diseñador entidad-relación cuando coincidan con este patrón.

## 8. Estilo de consultas DML

- Indentación con TAB.
- Nunca `SELECT *` — listar columnas explícitamente.
- Evitar tablas temporales (`#tmp`) — preferir variables tipo tabla (`DECLARE @t TABLE (...)`).
- Evitar cursores.
- Cada tabla nueva referenciada en el `FROM` empieza en su propia línea, con la relación del `JOIN` a continuación.
- Alias = nombre de tabla completo (sin prefijos de una sola letra tipo `a`, `b`); si la misma tabla aparece más de una vez, usar un alias descriptivo que la diferencie, no una letra suelta.
- En el `ON` del `JOIN`: primer campo = columna de la tabla que se está uniendo (referenciada), segundo = columna de la tabla base (referencia).
- Palabras reservadas de SQL en **MAYÚSCULAS** (`SELECT`, `FROM`, `INNER JOIN`, `WHERE`, `AND`...).

Ejemplo correcto:

```sql
SELECT
    TBL_MGE_Empresa.cpcNombEmpresa,
    TBL_MGE_TipoDocumento.cpcTipoDocumento
FROM TBL_MGE_Empresa
    INNER JOIN TBL_MGE_TipoDocumento
        ON TBL_MGE_Empresa.cpnID_TipoDocumento = TBL_MGE_TipoDocumento.cpnID_TipoDocumento
```

## 9. Cómo aplica esto al código Java (resumen — detalle en `database.instructions.md`)

- Nombre de tabla → `@Table(name = "TBL_<AREA>_<Nombre>")`.
- Nombre de columna → `@Column(name = "cpxNombreCampo")`, con el campo Java en camelCase **sin** el prefijo `cpx` (ej. columna `cpcNombEmpresa` → campo Java `nombEmpresa`).
- PK `cpnID_<Tabla>` → campo Java `id` en la propia entidad; cuando esa misma columna aparece como FK en otra tabla, el campo Java relacionado se nombra según la entidad referenciada (`empresa`, con `@JoinColumn(name = "cpnID_Empresa")`), no `idEmpresa` suelto salvo que el proyecto prefiera exponer el id crudo en un DTO.
- Las 5-6 columnas de auditoría se heredan de una única clase base `AuditableEntity` (`@MappedSuperclass`) — no se repiten campo por campo en cada entidad.
