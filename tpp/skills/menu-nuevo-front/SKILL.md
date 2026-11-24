---
name: menu-nuevo-front
description: Registra en el portal tpp-web-core una página nueva (menú) que embebe un microfrontend en iframe: componente y servicio con sus specs, ruta en new-core.routes.ts con MenuGuard, registro en index.ts y la URL bts_* en los 5 environments (local con el puerto, dev/qa/preprd/prod con el nombre del repo del front). Uso: /tpp:menu-nuevo-front <ruta new-core> <idMenu> <puerto-local> [ruta-portal].
argument-hint: "<ruta new-core> <idMenu> <puerto-local> [ruta-portal]"
disable-model-invocation: true
---

# Menú nuevo en el portal para un microfrontend

Argumentos recibidos: `$ARGUMENTS`

| Argumento | Ejemplo | Uso |
|---|---|---|
| `<ruta new-core>` | `new-core/documentacion/seguimiento-embarque` | Ruta de la página en el portal y en el microfrontend. Formato `new-core/<área>/<página>`. |
| `<idMenu>` | `10500` | Valor por defecto de `idMenu` que la página envía al microfrontend. |
| `<puerto-local>` | `4411` | Puerto de `ng serve` del microfrontend. |
| `[ruta-portal]` | `C:\...\Transversal\tpp-web-core` | Repo del portal. Si no se indica: el repo actual si es `tpp-web-core`; si no, búscalo subiendo desde el repo actual; si no aparece, pregunta. |

## Nombres derivados (muéstralos y confirma antes de escribir)

A partir de `new-core/<área>/<página>`:

- **Carpeta**: `src/app/pages/new-core/<área>/<página>/`
- **Clases**: `<Pagina>Component`, `<Pagina>Service` (PascalCase de `<página>`).
- **Selector**: `app-<página>`.
- **Clave de environment**: `bts_<área>_<página con - → _>` (p. ej. `bts_documentacion_seguimiento_embarque`).
- **Repo del front**: `tpp-web-<área>-<página con - → _>` (p. ej. `tpp-web-documentacion-seguimiento_embarque`). Depende de cómo se creó el repo: si el usuario da otro nombre, usa ese.
- **Título**: `New Core > <Área> > <Página en Title Case>`.

Si la ruta, la clave o el componente ya existen en el portal, detente y pregunta.

## Pasos

1. **Referencia primero**: abre una página hermana ya hecha del mismo `<área>` (p. ej. `documentacion/reportes` o `documentacion/seguimiento-embarque`) y copia su estilo exacto: componente con iframe, servicio, specs, formato y comillas.
2. **Componente** `<página>.component.ts`:
   - Plantilla `<iframe [src]="url" style="min-height: calc(100vh - 100px);"></iframe>`.
   - En `ngOnInit`, suscríbete a `queryParams` con `params = { idMenu: '<idMenu>', ...params }`.
   - Asigna `this.url = this._urlService.getSecureUrl('<ruta new-core>', params)`.
   - Haz `unsubscribe` en `ngOnDestroy`.
3. **Servicio** `<página>.service.ts`:
   - `getSecureUrl(basePath, extraParams)` lee `idToken` de `localStorage`.
   - Arma `${environment['bts_…']}${basePath}#?${queryParams}` y lo devuelve con `bypassSecurityTrustResourceUrl(...) // NOSONAR`.
   - Si no hay `idToken`, devuelve `''` con `console.warn`.
   - Atrapa los errores de `localStorage`.
4. **Specs** del componente y del servicio, iguales a los de la hermana: `idMenu` por defecto, override por query param, cambio de params, `ngOnDestroy`, `idToken` faltante, URL con y sin params y error de `localStorage`.
5. **Ruta** en `src/app/pages/new-core/new-core.routes.ts`, junto a las de su área:
   ```ts
   { path: '<ruta new-core>', component: <Pagina>Component, canActivate: [MenuGuard], data: { title: 'New Core > <Área> > <Página>' } },
   ```
6. **Registro** en `src/app/pages/new-core/index.ts`: import y alta en `COMPONENTS_NEW_CORE`.
7. **Environments**: agrega la clave junto a las de su área en los 5 archivos.

   | Archivo | Valor |
   |---|---|
   | `environment.ts` | `http://localhost:<puerto-local>/#/` |
   | `environment.dev.ts` | `https://portaldesa.tpp.com.pe/b2s/<repo-front>/browser/#/` |
   | `environment.qa.ts` | `https://portalqa.tpp.com.pe/b2s/<repo-front>/browser/#/` |
   | `environment.preprd.ts` | `https://portalpreprd.tpp.com.pe/b2s/<repo-front>/browser/#/` |
   | `environment.prod.ts` | `https://portal.tpp.com.pe/b2s/<repo-front>/browser/#/` |

   Verifica los dominios contra las claves `bts_*` vecinas de cada archivo; si difieren, usa los del archivo.
8. **Verifica**: los specs nuevos en headless y `ng build`. Reporta fallos nuevos separados de los que ya existían.
9. **No hagas commit** ni push.

## Entrega

- Archivos creados y modificados.
- Clave `bts_*` y URLs por ambiente.
- Resultado de tests y build.
- **Recordatorio**: el `idMenu <idMenu>` y la ruta `<ruta new-core>` se registran **manualmente** en el sistema de seguridad. Esta skill no genera SQL.
- **Comprobación cruzada**: el `baseHref` del microfrontend debe ser `/b2s/<repo-front>/browser/`, y el puerto local debe coincidir con su `ng serve`.
