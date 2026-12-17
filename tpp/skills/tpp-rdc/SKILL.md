---
name: tpp-rdc
description: Genera los Excel RDC (F-TIPDES-018, Registro/Pase de componentes) Cloud y On Premise de un pase TPP con los componentes modificados en el chat donde se implementó la HU. Úsala cuando pidan "el RDC", "registro de componentes", "ficha de pase" o canalizar los componentes modificados de una HU.
---

# RDC (F-TIPDES-018) de un pase

Se generan **dos archivos nuevos por pase**, a partir de las plantillas en `assets/`:
- **Cloud**: un repo por fila (`tpp-web-*` es Frontend/angular, `tpp-ms-*` es Backend/java).
- **On Premise**: un objeto de BD por fila (SP, tabla o trigger); la ruta se busca en el TFS clonado en `C:\tpcSistemas`.

Solo se genera el archivo que tenga componentes.

## Pasos

1. **Detectar qué cambió en esta conversación** (la HU implementada aquí). Revisa los archivos creados o editados y los comandos ejecutados:
   - **Cloud**: hay cambios en repos `tpp-web-*` o `tpp-ms-*`. Toma el nombre exacto de la carpeta raíz de cada repo (por ejemplo `tpp-ms-neg-documentacion-v.1.0.0`). Para confirmarlo, ejecuta `git status --short` en cada repo.
     - Repo creado en esta HU: `Nuevo`. Repo existente: `Modificado`.
   - **On Premise**: hay `.sql` creados o editados bajo `C:\tpcSistemas` (SP, tabla o trigger), o SPs ejecutados en la BD. Toma el nombre del objeto sin extensión.
     - Archivo creado: `Nuevo`. Archivo existente: `Modificado`.
     - Los scripts de datos sueltos (inserts, updates) van en `queries`, no como componentes.
   - Si solo hay cambios de un tipo, se genera solo ese archivo.
   - Muestra al usuario la lista detectada (Cloud y On Premise) y pide su confirmación antes de generar. No inventes componentes. Si el chat no basta, pregunta.
2. **Pedir al usuario lo que no esté claro**:
   - `titulo`: el título del proyecto (va en Carátula B4, en Ctrl.Cambio y en el nombre del archivo, por ejemplo `BTS NC Documentario`).
   - `hu`: la HU, que va en "Motivo/Sustento/Épica" (por ejemplo `HU 65 - Listado de descarga`).
   - `analista`: el desarrollador responsable de la HU (columna "Analista Responsable"). Obligatorio: pregúntalo siempre.
   - `lider`: el líder del proyecto (Ctrl.Cambio). Obligatorio: pregúntalo siempre.
3. **Escribir el JSON** en el scratchpad y ejecutar:
   ```
   python "<Base directory de esta skill>/scripts/generar_rdc.py" datos.json [--out-dir DIR]
   ```
   Por defecto los archivos se guardan en la carpeta de Descargas (`~/Downloads`), con el nombre `F-TIPDES-018_RDC_<titulo> - <funcionalidad o HU> - Cloud.xlsx` y `... - On Premise.xlsx`. Por ejemplo: `F-TIPDES-018_RDC_BTS NC Documentario - Modulo Seguimiento de Descargas - On Premise.xlsx`.
   - Pregunta al usuario la funcionalidad para el nombre. Si no indica ninguna, se usa la HU.
   - Los caracteres no válidos en un nombre de archivo (`\ / : * ? " < > |`) se cambian por `-`.
4. Si el script falla porque un objeto de BD tiene 0 o varias coincidencias en el TFS, confirma con el usuario la `ruta` y el `repositorio` y agrégalos a ese item.
5. Indica las rutas generadas y lista los componentes de cada archivo para que el usuario los revise.

## JSON de entrada

```json
{
  "titulo": "BTS NC Documentario",
  "hu": "HU 65 - Listado de descarga",
  "analista": "Nombre Apellido",
  "lider": "Nombre Apellido",
  "sprint": 1,
  "criticidad": "Media",
  "fecha": "2026-11-30",
  "cloud": [{"repo": "tpp-web-documentacion-reportes", "estado": "Modificado"}],
  "onpremise": [{"componente": "palTBL_MGE_LineaNavieraGrd", "estado": "Nuevo"}],
  "queries": ["Query NC Doc.sql"]
}
```

Opcionales: `funcionalidad` (para el nombre del archivo; por defecto la HU), `sprint` (1), `criticidad` (Media), `fecha` (hoy), `queries`, y `ruta` y `repositorio` en cada item on-premise.

## Qué llena el script

- **Pase de componentes** (desde la fila 7; se borran las filas del ejemplo):
  - Columnas fijas: Proyecto y Sistema `-`, Elaborado `TPP`, Criticidad `Media`.
  - Motivo: la HU.
  - Un componente repetido queda en una sola fila con los últimos datos.
  - Después de los datos quedan solo 2 filas vacías.
- **Carátula**: solo B4 (título). La fecha de emisión y la versión se mantienen como en la plantilla.
- **Ctrl.Cambio** (queda como segunda pestaña, después de Carátula): E2 a E5 (proyecto, sprint, HU y líder) y la fila V1.0.
- **Linea de Tiempo**:
  - Cloud: "Autorizar pase:" con `* repo` en Implementación Backend y en Implementación Frontend.
  - On Premise: "Canalizar SPs:" con los objetos, y "Ejecutar querys:" con los scripts.
  - Se eliminan las filas ocultas de la plantilla (secciones que no aplican a ese tipo de pase). Cada proceso queda con 2 filas vacías como máximo, se renumera la columna Item y debajo de Validación quedan solo 2 filas.
- **Rollback** (solo On Premise, indicación del DBA): fila 3 con Item `1` y Actividad "Se recupera del TFS". En Cloud la pestaña queda como en la plantilla.
- La **Ruta on-premise** es la carpeta del archivo en el TFS (solo `tpDesarrolloExterno` y `tpDesarrollo`). El **Repositorio** sale de la solución: `solBD_BDGEverandesExterno` → `BD_BDGEVERANDES` y `B_solBD_Everandes` → `B_solBD_Everandes`.

Para cambiar el formato, reemplaza las plantillas en `assets/` por un RDC más reciente; el script limpia sus datos al generar.
Prueba: `python scripts/test_generar_rdc.py`.
