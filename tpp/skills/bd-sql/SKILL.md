---
name: bd-sql
description: Trabajo con la BD SQL Server BD_GEVERANDES y sus stored procedures (palTBL_*) desde los microservicios TPP con MyBatis: convenciones de SP aprobadas por el DBA (Obt/Lst/Agr/Mod, Lst dinámico con sp_executesql, CREATE PROCEDURE con rollback DROP, sin RECOMPILE, tipos nativos, campos de auditoría), scripts SQL versionados, orden de despliegue, cómo probar un SP sin crear nada (consulta temporal de solo lectura), límites conocidos (INSERT EXEC anidado, columnas que no devuelve un listado) y tablas de seguridad (soluciones, menús, miembros, grupos). Úsala al crear o cambiar un SP, un mapper MyBatis o un endpoint que lee o escribe BD_GEVERANDES, o al investigar datos de seguridad.
---

# BD_GEVERANDES y stored procedures

## Reglas de trabajo

- **Nunca escribir en la BD compartida sin permiso explícito del usuario** (ni `CREATE`, `ALTER`, `UPDATE`, `INSERT`,
  `DELETE`). Se entrega el script; lo ejecuta el usuario o el DBA.
- Leer sí se puede (con autenticación de Windows: `sqlcmd -S <servidor> -d BD_GEVERANDES -E -C`), con cuidado de no
  mostrar datos personales más allá de lo necesario.
- Para probar un SP nuevo **sin crearlo**: ejecutar su cuerpo como lote con las variables declaradas
  (`DECLARE @cpcMiembro varchar(50) = 'usuario', @cpnID_SolucionTipo int = 7; <cuerpo>`). Las tablas temporales y
  variables de tabla no dejan nada en la BD.
- Con `sqlcmd` desde Git Bash, pasar el script con `-Q "$(cat archivo.sql)"` (la opción `-i` con rutas de Windows
  puede fallar con "-E and -U/-P mutually exclusive").
- Sin permiso `VIEW DEFINITION` no se puede leer el texto de un SP (`OBJECT_DEFINITION` devuelve NULL): deducir la regla
  ejecutándolo y comparando con las tablas (`SELECT TOP 0 * FROM tabla` muestra las columnas).

## Estándar de BD TPP (objetos nuevos)

Toda tabla, columna, clave o consulta nueva sigue el **Estándar de Base de Datos TPP** de la Jefatura de Sistemas con
las **revisiones del DBA (25/11/2026 y 01/12/2026)**: detalle en `references/estandar-bd-tpp.md` (leerlo al crear
tablas o columnas). **Si el documento y esta skill difieren, prevalece esta skill.** Lo esencial:

- Tablas `TBL_<AREA>_<NombreSingular>` (`MGE`, `SEG`, `OPE`, `DOC`, `LOG`, `FAC`…); PK `cpnID_<Nombre>` `BIGINT
  IDENTITY(1,1)`; FK con el nombre de la columna referenciada (`cpnID_<TablaReferenciada>`).
- Columnas `cp` + tipo (`n` numérico/bit, `c` texto, `d` fecha) + PascalCase: `cpcUrlSolucion`, `cpdFechaMovimiento`.
- **Tipos nativos siempre** (`BIGINT`, `INT`, `SMALLINT`, `VARCHAR(n)`, `DATETIME`, `DECIMAL(p,s)`, `BIT`…), también en
  parámetros de SP. **No usar `TDDU_*`** aunque el documento los liste.
- **Auditoría (7 campos obligatorios en tablas nuevas)**, con constraints con nombre (`DF_<Tabla>_<Campo>`,
  `FK_<Tabla>_EstadoRegistro`); usuarios `VARCHAR(50)` (y los parámetros `@cpcUsuario*` también):

  ```sql
  cpnID_EstadoRegistro SMALLINT    NOT NULL CONSTRAINT DF_TBL_XXX_Nombre_EstadoRegistro  DEFAULT 1,  -- FK a TBL_MGE_EstadoRegistro
  cpcUsuarioCreador    VARCHAR(50) NOT NULL CONSTRAINT DF_TBL_XXX_Nombre_UsuarioCreador DEFAULT '',
  cpdCreacion          DATETIME    NOT NULL CONSTRAINT DF_TBL_XXX_Nombre_Creacion       DEFAULT GETDATE(),
  cpcUsuarioCambio     VARCHAR(50) NOT NULL CONSTRAINT DF_TBL_XXX_Nombre_UsuarioCambio  DEFAULT '',
  cpdCambio            DATETIME    NULL,
  cpcUsuarioAnula      VARCHAR(50) NOT NULL CONSTRAINT DF_TBL_XXX_Nombre_UsuarioAnula   DEFAULT '',
  cpdAnula             DATETIME    NULL
  ```

  El back envía el usuario de negocio (no `CURRENT_USER`). `cpnID_EstadoRegistro`: `1` activo, `2` anulado (soft
  delete, nunca `DELETE` físico); al anular se llenan `cpcUsuarioAnula`/`cpdAnula` y no se tocan los de cambio. Las
  tablas existentes no se migran salvo pedido explícito.
- Restricciones `PK_<Tabla>`, `FK_<Origen>_<Destino>`, `AK_`, `IE_`, `IF_`, `DF_`.
- Una tabla nueva se entrega con sus 4 SP CRUD (`Obt`, `Lst`, `Agr`, `Mod`).

## Convenciones de SP

- Nombre: `pal` + tabla + operación: `Obt` (uno por PK), `Lst` (listado con filtros opcionales, joins permitidos),
  `Agr` (INSERT, id `OUTPUT` con `SCOPE_IDENTITY()`), `Mod` (UPDATE; siempre `cpcUsuarioCambio` y `cpdCambio =
  GETDATE()`), `Eli`/`ModEstado` (anulación lógica), `Cbo` (combo). **El listado con filtros de los SP nuevos es
  `Lst`**; `Grd`/`Gri` es nomenclatura antigua: se mantienen los `Grd` existentes, no se crean nuevos.
- **`Obt`**: SQL estático, **sin joins**, solo columnas de la tabla, filtro **solo por la PK** (no filtrar por
  `cpnID_EstadoRegistro`).
- **`Lst`**: **siempre SQL dinámico con `sp_executesql`**, parámetros opcionales `= NULL`, `WHERE 1 = 1` y cada filtro
  agregado con `IF @p IS NOT NULL SET @WHERE = @WHERE + N' AND Tabla.col = @p'`. El estado de la tabla principal es un
  parámetro opcional más, no un filtro fijo. **Nunca `(@p IS NULL OR col = @p)`** (genera mal plan; aplica también a
  `Agr`/`Mod` que filtren por parámetros opcionales).
- **`LIKE` sin concatenar `%` en el SP** (revisión DBA 23/12/2026): el backend envía el valor ya con los porcentajes
  (`%valor%`) y el SP solo compara: `SET @WHERE = @WHERE + N' AND Tabla.cpcCampo LIKE @cpcCampo'`. Nunca
  `LIKE ''%'' + @cpcCampo + ''%''`. El parámetro se declara con **al menos 2 caracteres más que la columna** (en el SP
  y en la lista de `sp_executesql`) para no truncar los `%`: columna `VARCHAR(120)` → `@cpcCampo VARCHAR(122)`. Filtro
  vacío: el backend envía `NULL`, no `%%`. Al cambiar un SP existente, **SP y backend se ajustan y despliegan juntos**:
  sin los `%`, el `LIKE` pasa a buscar igualdad.
- Lectura (`Obt`, `Lst`): `SET NOCOUNT ON` y `SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED`. Escritura: `SET NOCOUNT ON`.
- **Nunca `OPTION (RECOMPILE)`**, en ningún SP.
- **Sin funciones sobre columnas en `WHERE` ni en `ON`** (`ISNULL`, `COALESCE`, `RTRIM`, `CONVERT`, `CAST`… impiden
  usar índices). Columna que admite NULL: `col IS NOT NULL AND col = valor`; `NOT NULL`: `col = valor`. En `SELECT` y
  `ORDER BY` sí se permiten.
- **El `ON` va en la misma línea que el `JOIN`**, con sus condiciones adicionales:
  `INNER JOIN TBL_B ON TBL_B.cpnID_A = TBL_A.cpnID_A AND TBL_B.cpnEliminado = 0`.
- **Sin alias de tabla**: nombre completo (`TBL_OPE_Movimiento.cpnID_Movimiento`). Solo cuando es obligatorio (tabla
  temporal, `OUTER`/`CROSS APPLY`, subconsulta derivada, misma tabla dos veces) y **siempre empezando con `TBL_`**:
  `FROM #TBL_DOC_Filtro TBL_DOC_Filtro`, `TBL_MGE_Puerto TBL_MGE_PuertoDescarga`. Nunca alias cortos (`c`, `V`).
- Sin `[dbo].` ni corchetes innecesarios. Palabras reservadas en MAYÚSCULAS, nunca `SELECT *`, sin cursores.
- Un SP nuevo de lectura que reemplaza o acompaña a otro devuelve **las mismas columnas**, para reutilizar el mapeo en
  MyBatis (`@ResultMap`).
- Parámetros nuevos en un SP existente siempre con valor por defecto, para no romper a otros llamadores.

Esqueleto de `Lst`:

```sql
USE BD_GEVERANDES
GO

-- ********************************************
-- Descripcion : <qué hace / HU>
-- Modificacion: <dd/mm/aaaa - qué cambió> (solo al modificar)
-- Rollback    : DROP PROCEDURE palTBL_XXX_NombreLst;
-- ********************************************

CREATE PROCEDURE palTBL_XXX_NombreLst
(
    @cpnID_Param1         BIGINT   = NULL,
    @cpnID_EstadoRegistro SMALLINT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

    DECLARE @SQL   NVARCHAR(MAX);
    DECLARE @WHERE NVARCHAR(1000) = '';

    SET @SQL = N'
    SELECT
        TBL_XXX_Nombre.cpnID_XXX,
        TBL_XXX_Nombre.cpcDescripcion,
        TBL_MGE_EstadoRegistro.cpcEstadoRegistro,
        TBL_XXX_Nombre.cpdCreacion
    FROM TBL_XXX_Nombre
        LEFT JOIN TBL_MGE_EstadoRegistro ON TBL_MGE_EstadoRegistro.cpnID_EstadoRegistro = TBL_XXX_Nombre.cpnID_EstadoRegistro
    WHERE 1 = 1';

    IF @cpnID_Param1 IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_XXX_Nombre.cpnID_Param1 = @cpnID_Param1';

    IF @cpnID_EstadoRegistro IS NOT NULL
        SET @WHERE = @WHERE + N' AND TBL_XXX_Nombre.cpnID_EstadoRegistro = @cpnID_EstadoRegistro';

    SET @SQL = @SQL + @WHERE + N'
    ORDER BY TBL_XXX_Nombre.cpdCreacion DESC;';

    EXEC sp_executesql
        @SQL,
        N'@cpnID_Param1 BIGINT, @cpnID_EstadoRegistro SMALLINT',
        @cpnID_Param1         = @cpnID_Param1,
        @cpnID_EstadoRegistro = @cpnID_EstadoRegistro;
END
```

## Scripts versionados

- **Un objeto por archivo**, con el nombre del objeto (`palTBL_OPE_MovimientoLst.sql`); en el repo del microservicio,
  bajo `sql/` (cambios incrementales de tabla: `sql/AAAAMMDD_NNN_<accion>_<objeto>_<descripcion>.sql`).
- Encabezado obligatorio: `USE BD_GEVERANDES` (o `Terminal`) en la primera línea, `GO` en la siguiente, una línea en
  blanco y la cabecera de comentarios con `Descripcion`, `Modificacion` (al modificar) y **`Rollback`** = `DROP` del
  objeto (`-- Rollback    : DROP PROCEDURE palTBL_XXX_NombreLst;`).
- **`CREATE PROCEDURE` siempre** (nunca `ALTER` ni `CREATE OR ALTER`), también al modificar: el rollback de la
  cabecera ya indica el `DROP`. Igual con tablas, vistas y funciones (`CREATE`).
- **Sin `GRANT`**: los permisos los gestiona el DBA. En el pase, avisar que el SP nuevo necesita permiso de ejecución
  para el usuario del microservicio (sin él, el endpoint responde 500).
- Indicar el **orden de despliegue** ("1) este script, 2) el microservicio; si va al revés el endpoint responde 500
  'Could not find stored procedure'") y un `EXEC` de verificación.
- Sin snapshots previos (`*_pre_<motivo>.sql`): los SP se versionan en TFS.
- **Modificar un SP existente**: leer primero su definición (`SELECT OBJECT_DEFINITION(OBJECT_ID('dbo.<sp>'))`, no
  `sp_helptext`, que duplica saltos de línea) y cambiar **sobre esa definición**, preservando estructura, lógica,
  nombres de variables y comentarios (se agregan, no se reescriben). Como parte del cambio, **reemplazar los alias** por
  el nombre completo y quitar `[dbo].`/corchetes; otras desviaciones no se refactorizan de oficio (mencionarlas). Si no
  tienes el texto actual, no lo reescribas entero: describe los pasos exactos ("agregar en el SELECT…", "agregar el
  parámetro … = NULL").

## Scripts de seguridad de una aplicación: 1) menús 2) perfiles (formato de Seguridad TI)

Al crear o migrar una aplicación de MyTPP (p. ej. un monolito como Contratos) se **entregan dos scripts** para que el
DBA los ejecute en BD_GEVERANDES. Partir siempre de las plantillas del plugin tpp, ya probadas:
`skills/bd-sql/plantillas/sql/seguridad-app-1-menus.plantilla.sql` y `seguridad-app-2-perfiles.plantilla.sql`
(ejemplo real completo: `2026-11-19_seguridad_contratos_1_menus.sql` y `_2_perfiles.sql`). Solo se llenan los
bloques `DATOS` y los parámetros; no reescribir la lógica.

- **Script 1 · menús**: `@cpnID_Solucion` (NULL = crea la solución tipo 7 con nombre, descripción, versión `1.0` y URL
  `https://<aplicacion>.tpp.com.pe/`) y una tabla `@Menus` con un renglón por menú hijo, agrupado por padre (orden del
  padre, nombre, icono, orden del hijo, nombre, icono, **ruta de Angular**). Por cada padre crea el `TBL_SEG_Menu` de
  nivel 1 y en seguida sus hijos de nivel 2 con `TBL_SEG_Interface` (`cpcProgramaFuente` = ruta), `TBL_SEG_Formulario`
  (mismo id que la Interface), `TBL_SEG_MenuFormulario` y `TBL_SEG_SolucionMenuFormulario`, tomando cada id generado.
- **Script 2 · perfiles**: solo los **dos INSERT** del formato de Seguridad TI por perfil: `TBL_SEG_Miembro`
  (`cpcMiembro` = `GRP_TPP_<APP>_<ROL>`, `cpnAdministracion = 0` siempre: con 1 vería todas las soluciones,
  `cpcUsuarioCreador`) y `TBL_SEG_Grupo` con el mismo id (`cpnID_Grupo` = `cpnID_Miembro`) y **`cpcDescripcionGrupo` =
  el mismo código**: el login de MyTPP envía a las aplicaciones la descripción del grupo (`cpcPerfiles`), no el
  código, y la aplicación reconoce el perfil por el código (así están `GRP_TPP_Administradores` y los demás). Con
  "Contrato IA - Administrador" el perfil llegó con ese texto y la aplicación no lo reconocía (2026-11-19). Si el
  perfil ya existe con otra descripción, el script la corrige. Datos: `@Perfiles` (uno por rol +
  `GRP_TPP_<APP>_ADMINISTRADOR`). Los perfiles nuevos llegan al usuario recién al volver a iniciar sesión en MyTPP.
- **No asignar menús a perfiles ni perfiles a usuarios desde el script**: se hace en el módulo de seguridad. Se entrega
  la tabla Perfil → Menús (rutas) para hacerlo ahí. (Se intentó con `palTBL_SEG_MiembroSolucionMenuAgr` el
  2026-11-19 y falló: su parámetro del menú no es el del mapper del microservicio —Msg 8145— y además inserta
  `cpnAdministrarGrupo`, NOT NULL —Msg 515—.) Regla general: no suponer los parámetros de un SP por el mapper;
  leerlos de `sys.parameters`.
- **Ambos**: `@cpnSimular = 1` por defecto (hace todo, muestra el resultado y hace `ROLLBACK`; para guardar, `0`),
  validaciones antes de escribir (rutas en minúsculas sin barras extremas ni espacios, sin repetidas, padre coherente,
  solución existente, perfiles `GRP_TPP_…` en mayúsculas), idempotentes (ruta ya existente en la solución, padre con
  el mismo nombre en la solución o perfil existente: se reutilizan, no se duplican), `BEGIN TRY … BEGIN TRANSACTION … COMMIT` con `CATCH` que hace `ROLLBACK` y `THROW` (nunca
  `RETURN` dentro de una transacción: la deja abierta), resultado final con todos los ids y su estado, y consulta de
  verificación comentada al final.
- Guardar en **UTF-8 sin BOM y CRLF**. Con BOM, al copiar y pegar en SSMS el carácter invisible entra al inicio y
  falla el primer lote (`Msg 102 Sintaxis incorrecta cerca de ''`). Si al abrir el archivo en SSMS las tildes se ven
  mal: Archivo > Abrir con "Editor de SQL con codificación" > Unicode (UTF-8).
- Orden de despliegue: script 1 → script 2 → en el módulo de seguridad, menús de cada perfil (tabla Perfil → Menús) y
  perfiles de cada usuario → probar "Abrir" con un usuario de cada perfil.
- Errores encontrados en el formato manual (2026-11-19): `INSERT INTO TBL_SEG_Miembro (6 columnas) VALUES (5 valores)`
  (Msg 109: falla todo el lote), `RETURN` dentro de la transacción, `SET @cpnID_Grupo = SCOPE_IDENTITY()` tras insertar
  en `TBL_SEG_Grupo` (no tiene identidad: el id es el del miembro), padre "Portal My TPP" y solución "Gobierno de IA"
  copiados de otra aplicación y crear la solución aunque ya exista.
- Probar antes de entregar en **LocalDB** con un esquema simulado (`sqllocaldb create TPPPrueba -s`;
  `sqlcmd -S "(localdb)\TPPPrueba" -E -f 65001 -b -i script.sql`): simulación, guardado y segunda corrida sin
  duplicados. Nunca contra BD_GEVERANDES.

## Límites conocidos

- **INSERT EXEC no se puede anidar**: si un SP ya usa `INSERT … EXEC` por dentro (p. ej.
  `palTBL_SEG_MiembroMenuLst`), no se puede capturar su resultado desde otro SP. Reproducir la regla con las tablas.
- `palTBL_SEG_MenuLst` (menu/v1/listar) **no devuelve `cpnNivelMenu`**.
- Llamar a un SP por cada fila desde Java (N llamadas) es lento: preferir un SP que resuelva todo en una consulta.
- API Gateway corta a los 29 s: ninguna consulta de un endpoint puede acercarse a ese tiempo.

## Tablas de seguridad (las que más se usan)

| Tabla | Columnas clave |
| --- | --- |
| `TBL_SEG_Solucion` | `cpnID_Solucion`, `cpnID_SolucionTipo` (7 = Web IA), `cpcSolucion`, `cpcDescripcionSolucion`, `cpcUrlSolucion`, `cpcVersion`, `cpnID_EstadoRegistro` |
| `TBL_SEG_SolucionTipo` | `cpnID_SolucionTipo`, `cpcSolucionTipo` |
| `TBL_SEG_Menu` | `cpnID_Menu`, `cpnID_MenuPadre`, `cpcMenu`, `cpnNivelMenu` (padre 1, hijo 2), `cpnOrdenMenu`, `cpcMenuIcono` |
| `TBL_SEG_MenuFormulario` | `cpnID_MenuFormulario`, `cpnID_Menu`, `cpnID_Formulario` |
| `TBL_SEG_SolucionMenuFormulario` | `cpnID_SolucionMenuFormulario`, `cpnID_Solucion`, `cpnID_MenuFormulario`, `cpnID_EstadoRegistro` |
| `TBL_SEG_MiembroSolucionMenu` | `cpnID_Miembro`, `cpnID_SolucionMenu` (= `cpnID_SolucionMenuFormulario`), `cpnNivelPermiso`, `cpdFechaVencimiento` |
| `TBL_SEG_Miembro` | `cpnID_Miembro`, `cpcMiembro` (usuario o grupo), `cpnAdministracion`, `cpnInhabilitado` |
| `TBL_SEG_GrupoMiembro` | `cpnID_Grupo` (= `cpnID_Miembro` del grupo), `cpnID_Miembro`, `cpnID_EstadoRegistro` |

La ruta del menú es `cpcControlador`/`cpcProgramaFuente` del formulario: debe ser igual a la ruta de Angular
(ver skill `tpp:integracion-mytpp`).

## Menú de una solución (`palTBL_SEG_MiembroMenuLst`, lo usa tpp-app-core `listarmenu`)

- Parámetros `@cpcMiembro` y `@cpnID_Solucion` (default **11** = tpp-web-core). Por solución: MyTPP 17,
  Contrato IA 18, NVOCC 16 (`listarmenu?cpnIdSolucion=16&cpMiembro=…`).
- Llama a `palTBL_SEG_MiembroSolucionMenuLstPermiso`:
  - **Administrador** (el usuario, un grupo suyo —recursivo— o un usuario que le hereda permisos vigente en
    `TBL_SEG_UsuarioSustituto` con `cpnAdministracion = 1`): **todos** los menús de la solución, incluso inactivos
    (aparecen con sufijo " (I)"). Por eso un admin ve menús nuevos sin asignárselos.
  - Todos los usuarios: menús con `TBL_SEG_Menu.cpnMostrarSiempre = 1`.
  - Usuario normal: `TBL_SEG_MiembroSolucionMenu` (usuario o grupo, `cpnNivelPermiso > 0`), todo con estado 1.
- tpp-app-core arma el árbol: padres = filas con nivel de padre 1; hijos y nietos por `cpnID_MenuPadre`.

## Registro de una aplicación y sus menús (endpoints del microservicio de seguridad, en este orden)

1. `solucion/v1/agregar` (nombre, `cpcUrlSolucion`, `cpcVersion` —default `V.1.0.0`—, tipo 7) → `cpnID_Solucion`.
2. Por cada menú padre, en orden (padre 1 y sus hijos, luego padre 2 y sus hijos…):
   - `menu/v1/agregar` del padre (`cpnID_MenuPadre: null`, `cpnNivelMenu: 1`, `cpnOrdenMenu` 1, 2, 3…) → `cpnID_Menu`.
   - Por cada hijo: `menu/v1/agregar` (`cpnID_MenuPadre` = id del padre, `cpnNivelMenu: 2`) → `formulario/v1/agregar`
     (con su Interface; `cpcProgramaFuente` = **ruta de Angular**) → `menu-formulario/v1/agregar` →
     `solucion-menu-formulario/v1/agregar` (con `cpnID_Solucion`).
3. Todos los `agregar` devuelven el id generado (aunque el ejemplo de Swagger muestre `null`): usar ese id en el
   siguiente paso. Si un paso falla, informar en qué menú quedó y no seguir con los demás.
4. `solucion/v1/modificar`: primero `obtener` y reenviar todo (tipo, versión, estado); `cpcVersion` es `NOT NULL`.

## Regla de acceso por usuario (referencia: `palTBL_SEG_MiembroSolucionLst`)

1. `@Miembros` = el usuario (no inhabilitado) + sus grupos activos.
2. Si alguno tiene `cpnAdministracion = 1` → todas las soluciones del tipo.
3. Si no → soluciones con algún `TBL_SEG_MiembroSolucionMenu` de `@Miembros` sobre un `SolucionMenuFormulario` activo
   y sin vencer.
4. Mismas columnas que `palTBL_SEG_SolucionGrd`, ordenado por nombre.

## MyBatis (patrón del microservicio de seguridad)

```java
@Select("EXEC palTBL_SEG_SolucionGrd @cpnID_SolucionTipo = #{cpnID_SolucionTipo}")
@Results(id = "solucionPorTipo", value = { @Result(property = "cpnID_Solucion", column = "cpnID_Solucion"), /* … */ })
ArrayList<SolucionResponse> listarPorTipo(Integer cpnID_SolucionTipo);

@Select("EXEC palTBL_SEG_MiembroSolucionLst @cpcMiembro = #{cpcMiembro}, @cpnID_SolucionTipo = #{cpnID_SolucionTipo}")
@ResultMap("solucionPorTipo")
ArrayList<SolucionResponse> listarPorMiembro(@Param("cpcMiembro") String cpcMiembro,
                                             @Param("cpnID_SolucionTipo") Integer cpnIdSolucionTipo);
```

- Agregar con id generado: `SET NOCOUNT ON; DECLARE @id INT; EXEC sp @id = @id OUTPUT, …; SELECT @id AS cpnID_X`.
- Al cambiar un `@Results` existente (p. ej. ponerle `id`), el endpoint que lo usa no cambia: mismo SP, columnas y JSON.
- Filtros `LIKE`: los `%` se arman en **Java** (service), no en el SQL del mapper ni en el SP; el mapper pasa el valor
  tal cual (`@cpcSolucion = #{cpcSolucion, jdbcType=VARCHAR}`). Filtro vacío o en blanco → `null`, no `"%%"`:

  ```java
  String filtro = (texto == null || texto.isBlank()) ? null : "%" + texto.trim() + "%";
  ```


> Rutas `skills/...`: relativas a la raíz del plugin `tpp`. Desde la carpeta de esta skill, sube dos niveles (`../../skills/...`).
