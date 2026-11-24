# Feature frontend TPP

Esta guía es para **modificar o ampliar pantallas existentes**. Pantalla nueva → `front-pantalla.md`; servicio/interfaces de un backend → `front-servicio.md`; modal/filtro/componente → `front-componente.md`; proyecto nuevo → `/tpp:front-nuevo` o `/tpp:front-nuevo-ux`. Tests y trampas de Karma: `front-tests.md`. Migración de versiones: `front-migracion.md`.

## Antes de tocar nada

1. Identifica el repo (`tpp-web-ingreso_vehicular`, `tpp-web-checker_balancero`, `tpp-web-doc-visor_direccionamiento`, `tpp-web-salida-vehicular`, `tpp-web-visor-cita`, `tpp-web-mantenimiento_placa_flota`…) y lee el componente + su `.spec.ts` + el servicio relacionado. Otros repos suelen tener ya el servicio que necesitas (p. ej. `placa.service.ts` en visor_direccionamiento llama a `listar-transporte-licencia-conducir`): cópialo como referencia.
2. Si el flujo depende de un endpoint, **verifica el contrato en el backend** (controller y modelo en `tpp-ms-*`): ruta, método, nombres JSON exactos (`cpnID_…`, `cpcBreveteChofer`), campos obligatorios.

## Convenciones del código

- **Standalone components** con `imports: [...]` (sin NgModules), `templateUrl`, control flow nuevo `@if / @else / @for (… track …)`. Evita `*ngIf/*ngFor` (marcados deprecated).
- **PrimeNG 21**: `p-button`, `p-dialog`, `p-radiobutton`, `p-toast`, `p-datepicker`, `p-inputgroup`, `p-divider`, `p-message`. `primeng/dropdown` ya no existe → `primeng/select`. `MessageService` se declara en `providers` del componente.
- **Estilos**: Tailwind 3.4 + clases TPP (`tpp-card`, `tpp-card-body`, `tpp-card-footer`, `tpp-form`, `tpp-label`, `tpp-label-required`, `tpp-section-header`, `tpp-shadow`). Colores `tpp-primary-*`, `tpp-surface-*`. Iconos Tabler: `ti ti-search`, `ti ti-camera`, etc.
- **Servicios**: `@Injectable({ providedIn: 'root' })`, `HttpClient`, URL base desde `environment` (`env.neg_mge_maestra`, `env.ingreso_vehicular`, `env.neg_cita`, `env.neg_ocr`…). Alias de import: `@services/`, `@model/`.
- **Environments**: hay 5-6 archivos (`environment.ts`, `.dev`, `.qa`, `.prod`, `.preprd`). Si agregas una clave, agrégala en TODOS. `environment.ts` suele tener URLs locales del dev: no lo "limpies" ni lo commitees por error.
- **Navegación entre vistas**: `router.navigate(['../validacion'], { relativeTo: this.route, queryParams: {...} })`; los datos que la vista siguiente necesita viajan por `queryParams` (placa, `cpcLicenciaConducir`, `modo`) o por `state`.
- **Modos del visor de ingreso**: `selectGeneral` = `expo` | `emb` | `vacioTransito` (por defecto `expo`); cada modo tiene su flujo (expo → lista de citas; emb → `buscarEmbarquePorPlaca`; vacioTransito → maestra `transporteterrestre` + `transportelicencia`, sin citas).
- **Feedback al usuario**: `messageService.add({ severity, summary, detail, life })`; estados de carga con flags (`photoLoading`, `buscandoBrevete`) y `[loading]` en `p-button`.
- **Errores de red**: siempre `error:` en el subscribe; si falla un paso secundario (p. ej. buscar chofer), continúa el flujo con valores vacíos en vez de bloquear.

## Receta: consumir un endpoint nuevo

1. Interfaz TS con los nombres JSON del backend.
2. Método en el servicio (`http.post<T[]>(`${this.endpoint}/…`, body)`), sin lógica de UI.
3. En el componente: llamar, manejar `next`/`error`, normalizar (mayúsculas, quitar `-`), filtrar coincidencia exacta si el backend busca por LIKE.
4. Template: usar solo lo necesario; `[disabled]`, `[loading]`, mensajes con `@if`.
5. Spec: spy del servicio (`jasmine.createSpyObj`), casos ok / vacío / error / navegación. Ver `front-tests.md`.
6. Correr los specs afectados (no toda la suite) y reportar fallos previos separados de los nuevos.

## Cuidado al editar

- Si editas con scripts, **no uses `replace` global** sin comprobar cuántas coincidencias hay: un texto repetido en dos componentes (p. ej. `[brevete]=` en vacío y en embarque) se modifica en ambos y rompe el otro (NG8002 "Can't bind to X").
- Cambios de `@Output`/`@Input` entre componentes: edita primero el hijo y después el padre; el `ng serve` puede mostrar un overlay rojo de la compilación intermedia (se quita guardando o reiniciando).
- Respeta tabs/espacios y CRLF del archivo (mira líneas vecinas antes de `Edit`).
- No hagas commit salvo petición.
