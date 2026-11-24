# Pantalla nueva en un front TPP

Complementos: servicios/interfaces → `front-servicio.md`; componentes compartidos/modales → `front-componente.md`; tests → `front-tests.md`; cambios a pantallas existentes → `front-feature.md`; proyecto nuevo → `/tpp:front-nuevo` o `/tpp:front-nuevo-ux`.

## Referencia viva (léela antes de escribir)

`tpp-web-mantenimiento_placa_flota`:
- Rutas: `src/app/app.routes.ts` (lazy `loadComponent` + `canActivate: [AuthGuard]`; redirecciones `bts/<slug>` e `inicio/bts/<slug>` para cuando el portal embebe el front; `not-found`, `unauthorized`, `**`).
- Vista principal: `src/app/visor/visor.component.{ts,html}` (tabla `p-table`, toolbar, filtros, buscador, modales).
- Subcomponentes: `components/filtros`, `components/modal-placa`, `components/modal-cambiar-estado`, `components/modal-importar-masa`.
- Compartidos: `shared/components/{buscador,table-empty,table-loading,info-*}`, `shared/primeng-shared.module.ts`, `shared/utils/estado.ts`.
- Columnas y mapeo: `core/utils/visor.ts` (`HEAD`, `mapXToVisor`), `core/models/visor.models.ts`.
En `tpp-web-ingreso_vehicular` el estilo es otro (vistas en `views/<feature>/`, rutas por feature `ingreso-vehicular.routes.ts`, DI por constructor, alias `@services/` `@model/`): **respeta el estilo del repo donde trabajes**.

## Estructura de una pantalla (placa_flota / checker)

```
src/app/<feature>/<feature>.component.{ts,html,spec.ts}
src/app/components/<modal|filtros>/…        (hijos específicos de la pantalla)
src/app/services/<backend>-<entidad>.service.ts (+ spec)
src/app/core/models/interfaces/<entidad>.interface.ts   (I<Entidad>, request params)
src/app/core/models/<feature>.models.ts     (modelo de fila de la tabla)
src/app/core/utils/<feature>.ts             (HEAD de columnas + mapeadores)
```
Alias: `@core/*`, `@shared/*`, `@env/*` (tsconfig `paths`).

## Receta

1. **Ruta**: agrega en `app.routes.ts` `{ path: '<slug>', canActivate: [AuthGuard], loadComponent: () => import('./<feature>/<feature>.component').then(m => m.XComponent) }` y las dos redirecciones `bts/<slug>` y `inicio/bts/<slug>` si el portal lo enlaza por ahí.
2. **Servicio + interfaces** del backend (contrato real del controller; ver `front-servicio.md`).
3. **Modelo de fila + `HEAD` + mapeador** (`core/utils/<feature>.ts`): la tabla muestra un modelo plano ya formateado (textos, estados, fechas), no la respuesta cruda.
4. **Componente**:
   - Standalone, `imports: [CommonModule, PrimengSharedModule, ButtonModule, ToastModule, TableEmptyComponent, TableLoadingComponent, …]`, `providers: [MessageService]`.
   - `inject()` para servicios, `signal()`/`WritableSignal` para catálogos (listas de selects), flags `loading`, `showModal…`.
   - `loadX(params = {})`: `loading = true` → llamada → `next` mapea y `loading = false`; `error` → `messageService.add({ severity: 'error', … })`, lista vacía, `loading = false`.
   - Búsqueda "search-as-you-type": `Subject<string>` + `distinctUntilChanged` + `switchMap` (cancela respuestas viejas) + `takeUntilDestroyed()`, armado en el **constructor**; mínimo 3 caracteres.
   - Alta/edición con modal hijo: `@Input() visible/editData`, `@Output() visibleChange/guardar…`; el padre llama al servicio y recarga la tabla.
5. **Plantilla**: contenedor `tpp-section` → `tpp-section-header` (título `tpp-section-title` + contador/actualización) → `tpp-toolbar-actions` con `tpp-button-group` (botones `p-button size="large" styleClass="tpp-shadow"`, iconos `ti ti-plus`, `ti ti-cloud-upload`) y buscador → `tpp-table-wrapper` con `p-table` (`styleClass="tpp-table-mobile"`, `[paginator]="true"`, `[rows]="10"`, `[rowsPerPageOptions]="[5,10,20]"`, `[loading]`, `[showLoader]="false"`, celdas de cabecera `tp-table-head-cell`) y estados vacío/cargando con `app-table-empty` / `app-table-loading`. Responsive: mostrar/ocultar con `hidden sm:block`, `lg:hidden`.
6. **Estados y colores**: reutiliza `shared/utils/estado.ts` (`ESTADOS_UI`) y `info-tag` en vez de inventar badges.
7. **Specs** del componente y de cada servicio/modal nuevo (`front-tests.md`). Corre solo los specs afectados.
8. **Verifica** con `npx ng build` si tocaste rutas/imports (errores de template como NG8002 salen en compilación) y reporta fallos previos separados de los nuevos.

## Reglas

- Token/sesión: `AuthGuard` + `AuthService` (token `idToken` por query param o storage) y el interceptor de `tpp-lib-refresh` en `app.config.ts`; no los reimplementes.
- Hash routing (`withHashLocation()`) en placa_flota: los links y `router.navigate` van sin `#`.
- Mensajes al usuario en español, `life` 3000–5000 ms.
- No dejes datos de ejemplo ("100 Registros - 19/05/2025") hardcodeados: enlázalos al estado real.
- No cambies `environment*.ts` salvo para agregar la URL del backend nuevo (en TODOS los archivos).
- Sin commit salvo petición.
