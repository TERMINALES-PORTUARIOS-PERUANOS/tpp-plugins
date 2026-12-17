# Estándar de Base de Datos TPP

Fuente: `Standart_de_SQL_2020_V2.pdf` (TPP-AD-ST-Estándar_Base_de_Datos, Jefatura de Sistemas; v02 15/04/2013 Pedro Valle, v03 02/02/2020 Abimael Cisneros).
Ruta original: `OneDrive - TERMINALES PORTUARIOS PERUANOS\2. Área SDC\2. Estandares\Standart_de_SQL_2020_V2.pdf`.

> **Precedencia.** Lo que diga el `SKILL.md` de la skill `tpp:bd-sql` (reglas del equipo y revisiones del DBA, p. ej. 25/11/2026) prevalece sobre este documento cuando difieran.
> **Tipos `TDDU_*`: NO usar.** El documento aún los lista, pero se deben usar **tipos de datos nativos** de SQL Server (`BIGINT`, `INT`, `SMALLINT`, `VARCHAR(n)`, `DATETIME`, `DECIMAL(p,s)`, `BIT`…), también en parámetros de SP. Indicación del usuario, 25/11/2026.

---

## 1. Base de datos

- Motor: Microsoft SQL Server.
- Nombre: prefijo `BD_` + nombre descriptivo (empresa/grupo). Ej.: `BD_GEVERANDES`, `BD_TPP`, `BD_GrupoTPPReporte`. Las BD antiguas se mantienen.
- **Grupos lógicos (filegroups):** `GRP_` + 3 letras del área (`GRP_MGE` generales, `GRP_DOC` documentarias, `GRP_OPE` operaciones, `GRP_SEG` seguridad). Para agrupar tablas de un mismo documento: `GRP_DOC_MDO`, `GRP_SEG_Auditoria`. No usar el grupo `PRIMARY`.
- **Archivos de datos:** nombre de la BD + grupo lógico sin `GRP` + `_AAAAMM`; `.MDF` principal, `.NDF` secundarios, `.LDF` log. Ej.: `D:\MSSQL\DATA\BD_GrupoTPP\BD_GEverandes_SEG_Auditoria_201108.NDF`.
  - Tamaño inicial 64 MB; crecimiento de 64 MB (limitado). Poco transaccionales: 64 MB ilimitado.
- **Log:** nombre de la BD + `_Log` (`BD_GEverandes_Log.LDF`), de preferencia en otro disco (en DEV/QA misma carpeta). Archivos adicionales: `_Log_AAAAMM`.
- Resto de la configuración: por defecto.

## 2. Diagramas

`DGR_` + 3 letras del sistema + `_` + descripción. Ej.: `DGR_OPE_Recepcion`.

## 3. Tablas

### 3.1 Nombre
- `TBL_` + 3 letras del área de origen + `_` + nombre **en singular**. Ej.: `TBL_OPE_Almacen`, `TBL_SEG_UsuarioGrupo`.
- Tablas usadas por varias áreas o con el mismo significado en varias: `MGE` (Maestro Genérico). Ej.: `TBL_MGE_Persona`, `TBL_MGE_Pais`.
- Tablas de un mismo documento: área + nombre del documento + parte. Ej.: `TBL_OPE_ControlRecepcion`, `TBL_OPE_ControlRecepcionDetalle`.

### 3.2 Tipos definidos por el usuario
El documento define `TDDU_*` (`TDDU_IDBig`, `TDDU_EstadoRegistro`, `TDDU_FechaCreador`…). **No usarlos: tipos nativos** (ver nota arriba).
- Fechas de creación y actualización las asigna el **servidor de BD**: en `INSERT` se omiten (default) y en `UPDATE` la fecha de modificación se asigna con la fecha del servidor (`GETDATE()`).

### 3.3 Tipos para parámetros de valores de tabla (TVP)
`TDDUTVP_` + tabla que recibe los datos (+ descripción si hay más de uno).

### 3.4–3.5 Campos no clave
- Prefijo `cp` + tipo + nombre: `cpn` numérico/moneda/decimal/bit, `cpc` texto (`char`, `varchar`, `text`), `cpd` fecha/hora, `cpi` imagen, `cpo` objeto. Ej.: `cpnCantidadDetalleCaja`, `cpdFechaNacimiento`.
- No permiten `NULL` y tienen valor por defecto, salvo excepciones.

### 3.6 Clave identity
`cpnID_` + nombre de la tabla sin `TBL_` ni área. `INT IDENTITY`; en tablas de movimientos `BIGINT`. No nulo. Ej.: `TBL_OPE_Recepcion` → `cpnID_Recepcion`.

### 3.7–3.8 NULL, constraints y defaults

| Tipo de campo | NULL | Constraint | Default |
|---|---|---|---|
| Identity | No | > 0 | Correlativo |
| Foráneo obligatorio | No | Dato de referencia | Si es necesario |
| Foráneo no obligatorio | Sí | Dato de referencia | Si es necesario |
| String obligatorio | No | `<> ''` | Si es necesario |
| String no obligatorio | No | Si es necesario | Si es necesario |
| Numérico (siempre con dato) | No | Si es necesario | 0 u otro |

- Excepciones a NULL: fechas que no aplican al crear el registro y foráneos que se registran después.
- Strings: nunca `NULL`; default `''` cuando el dato no es obligatorio. Numéricos usados en operaciones: nunca `NULL`.
- Auditoría de creación (usuario, fecha, PC): obligatoria, `NOT NULL`, sin espacios. Defaults posibles: `CURRENT_USER`, `CURRENT_TIMESTAMP`, `HOST_NAME()`.
- Auditoría de modificación: usuario y PC `NOT NULL` (admiten `''`); fecha de modificación admite `NULL`.

### 3.9–3.13 Claves e índices
- PK: `PK_` + nombre de la tabla.
- Alternate key: `AK_` + campos. Inversion entry: `IE_` + campos.
- FK: `FK_` + tablas/campos. Inversion FK: `IF_` + tabla hija + tabla padre.
- Se aceptan los nombres que genere el diseñador E-R.

## 4. DML

- Indentación con TAB.
- Nunca `SELECT *`: listar columnas.
- Preferir **variables tabla** sobre tablas temporales; evitar cursores.
- Cada tabla nueva del `FROM` en su propia línea, comenzando por el tipo de relación (`INNER JOIN`…).
- **Alias = nombre de la tabla** (o sin prefijos); nunca alias de una letra. Si la misma tabla se usa dos veces, el nombre + algo que la distinga.
- En el `ON`, el primer campo es el de la tabla que se une y el segundo el de la tabla de referencia: `INNER JOIN TBL_B ON TBL_B.cpnID_A = TBL_A.cpnID_A`. Condiciones adicionales con `AND` (ver formato en el `SKILL.md` de la skill `tpp:bd-sql`).
- Palabras reservadas en MAYÚSCULAS.

## 5. Vistas

`vis` + tabla principal. Ej.: `visTBL_MGE_Ubigeo`.

## 6. Procedimientos almacenados

### Nombre
`pal` + nombre de la tabla + operación:

| Sufijo | Uso |
|---|---|
| `Agr` | Agregar |
| `Mod` | Modificar |
| `Eli` | Eliminar |
| `Obt` | Obtener un registro (solo columnas de la tabla) |
| `Lst` | Lista asociada a otras tablas |
| `Rep` | Reporte |
| `Cbo` | Combo clave-valor |
| `Gri` / `Grd` | Grilla |
| `ModEstado` | Cambio de estado (eliminación lógica) |

- Procesos especiales: sufijo descriptivo **después** de la operación: `ObtActivos`, `LstActivos`, `AgrSuplentes`, `ModEspecial`, `LstPendiente`, `LstSinRecalada`.
- Masivos: `AgrXML` (XML), `AgrPVT`/`TVP` (parámetros de valores de tabla).
- Otros: nombre relacionado con la tabla de donde se obtienen principalmente los datos.

### 6.1 Cabecera de documentación
```sql
--**********************************************
-- Autor - Creación : <autor> - <dd/mm/aaaa>
-- Descripción      : <qué hace>
-- Modificación     : Controlado por TFS
--**********************************************
```
(El formato vigente del equipo, con `Descripcion` / `Modificacion` / `Rollback`, está en el `SKILL.md` de la skill `tpp:bd-sql`.)

### 6.2 Sentencias iniciales
`SET NOCOUNT ON`; en consultas y reportes también `SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED`.

### 6.3 Parámetros
Mismo nombre que el campo (`@cpnID_TipoDespacho INT = NULL OUTPUT`, `@cpcTipoDespacho VARCHAR(50)`, `@cpdFechaVigencia DATETIME = NULL`). Los que no son campos siguen el mismo patrón de prefijos.

### 6.4 Retorno de identity
Parámetro `OUTPUT` con el nombre del campo; asignar con `SCOPE_IDENTITY()`. En el `INSERT` se omite la columna identity.

### 6.5–6.7 Errores y transacciones
- Retornar `0` = éxito, `1` = error (`RETURN`).
- `BEGIN TRANSACTION` lo más tarde posible, justo antes del `INSERT/UPDATE/DELETE`.
- Patrón:
  ```sql
  BEGIN TRANSACTION
  -- código
  IF @@ERROR <> 0 GOTO Error
  IF @@TRANCOUNT > 0 COMMIT TRANSACTION
  RETURN 0
  Error:
  IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
  RETURN 1
  ```
- Al llamar a otro SP: `DECLARE @return_status BIT = 0; EXEC @return_status = palX ...; IF @@ERROR <> 0 OR @return_status <> 0 GOTO Error`.
- Errores de negocio: `RAISERROR ('mensaje', 16, 1)` seguido de `IF @@ERROR <> 0 GOTO Error` (error 50000, controlable desde el cliente).

## 7. Funciones

`fun` + tabla principal + descripción; genéricas `funMGE_` (ej.: `funMGE_Feriado`). Misma cabecera que los SP.

## 8. Variables

Locales: `@` + `I` + tipo + nombre (`@InDato` numérico, `@IcDato` texto). Si representan un campo, el nombre del campo (`@cpnID_Almacen`).

## 9–11. Cursores, temporales y variables tabla

- Cursores (evitar): `cur` + tabla. Ej.: `curMGE_Empresa`.
- Tablas temporales (evitar): `#tem` + tabla. Ej.: `#temMGE_Empresa`.
- Variables tabla (preferidas): `@vta` + tabla. Ej.: `@vtaMGE_Empresa`.

## 11.1–11.5 Seguridad, reglas y triggers

- Usuarios y permisos según políticas de seguridad (los gestiona el DBA; no van en los scripts de SP).
- Roles: `rbd_` + función. Ej.: `rbd_Tpp`.
- Check constraints: `CHK_` + descripción (`CHK_MayorCero`, `CHK_NoEspacios`); no usar `sp_bindrule`. Strings sin espacios y numéricos sin negativos, salvo excepciones.
- Defaults: `DF_` + descripción.
- Triggers: `tri` + tabla + `Agr`/`Mod`/`Eli` (+ descripción). Ej.: `triTBL_MGE_EmbarcadorAgr`.

## 11.6 Campos estándar

- Auditoría según el documento: `cpdFechaCreador`, `cpcUsuarioCreador`, `cpcEstacionCreador`, `cpdFechaModificador`, `cpcUsuarioModificador`, `cpcEstacionModificador`. **En BD_GEVERANDES el equipo usa** `cpnID_EstadoRegistro`, `cpcUsuarioCreador`, `cpdCreacion`, `cpcUsuarioCambio`, `cpdCambio`, `cpcUsuarioAnula`, `cpdAnula` (ver el `SKILL.md` de la skill `tpp:bd-sql`).
- Estado: `cpnID_EstadoRegistro` (FK a `TBL_MGE_EstadoRegistro`): `1` Activo, `2` Inactivo, `3` Anulado. Activo/Inactivo en maestros; Activo/Anulado en transaccionales.
- `cpnEliminado`: eliminación lógica; al eliminar se graba el mismo id del registro (antes verificar que no esté referenciado; si lo está, inactivar). Puede formar parte de claves secundarias.
- `cpnDuplicacion`: permite romper la unicidad de claves secundarias cuando se requiere duplicar.
