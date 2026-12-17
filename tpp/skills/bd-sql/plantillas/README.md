# Plantillas de código ya probado

Código real de los repos TPP que ya pasó pruebas, Sonar y uso real. **Cópialo y adáptalo** en lugar de escribirlo de cero.

| Carpeta | Origen | Para qué |
| --- | --- | --- |
| `sql/` | `tpp-ms-sop-gestion_seguridad` y Contratos | Ejemplos de script SQL: columna nueva + SPs, SP nuevo con regla de acceso, y **scripts de seguridad de una aplicación** (`seguridad-app-1-menus.plantilla.sql`, `seguridad-app-2-perfiles.plantilla.sql` y el ejemplo real de Contratos) |

## sql

Ejemplos con el estándar del DBA (25/11 y 01/12/2026), un objeto por archivo. El resultado del `Grd` y del `Lst` se
comparó en DEV contra los SP desplegados (mismas filas).

- `20261115_001_alter_TBL_SEG_Solucion_add_cpcUrlSolucion.sql`: migración de columna nueva (`NOT NULL` con default
  `''` y constraint con nombre, rollback en la cabecera), orden de despliegue, pasos para los SP cuyo texto no se
  tiene (`Obt`, `Agr`, `Mod`, `Cbo`) y verificación.
- `palTBL_SEG_SolucionGrd.sql`: modificación de un SP existente con la columna nueva: listado dinámico con
  `sp_executesql` e `IF @p IS NOT NULL`, tipos nativos, `CREATE PROCEDURE` con rollback `DROP`.
- `palTBL_SEG_MiembroSolucionLst.sql`: `Lst` nuevo con regla de acceso: tabla temporal `#TBL_…` con alias `TBL_…`
  (una variable tabla no se ve dentro de `sp_executesql`), filtro dinámico, mismas columnas que el `Grd`.
