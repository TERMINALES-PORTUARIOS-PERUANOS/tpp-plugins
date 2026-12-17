# Plantillas de código ya probado

Código real de los repos TPP que ya pasó pruebas, Sonar y uso real. **Cópialo y adáptalo** en lugar de escribirlo de cero.

| Carpeta | Origen | Para qué |
| --- | --- | --- |
| `sql/` | `tpp-ms-sop-gestion_seguridad` y Contratos | Ejemplos de script SQL: columna nueva + SPs, SP nuevo con regla de acceso, y **scripts de seguridad de una aplicación** (`seguridad-app-1-menus.plantilla.sql`, `seguridad-app-2-perfiles.plantilla.sql` y el ejemplo real de Contratos) |

## sql

> ⚠️ Los dos ejemplos de SP (`2026-11-15_…` y `2026-11-16_…`) son anteriores a la revisión del DBA (25/11 y
> 01/12/2026): usan `CREATE OR ALTER`, `[dbo].`, `GRANT` y `(@p IS NULL OR col = @p)`. Tómalos solo por su lógica;
> el formato de SP vigente es el de `SKILL.md` (sección "Convenciones de SP" y "Scripts versionados").

- `2026-11-15_…cpcUrlSolucion.sql`: columna nueva idempotente + SP `Grd` completo + pasos para los SP que no se
  tienen (`Obt`, `Agr`, `Mod`, `Cbo`) + verificación.
- `2026-11-16_palTBL_SEG_MiembroSolucionLst.sql`: SP nuevo con variables de tabla (sin `#tmp` ni cursores),
  regla de acceso, mismas columnas que el `Grd`, orden de despliegue y verificación.
