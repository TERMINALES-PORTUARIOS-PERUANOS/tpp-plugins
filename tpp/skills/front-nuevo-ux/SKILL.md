---
name: front-nuevo-ux
description: Crea un microfrontend Angular del portal TPP en el repo actual a partir de un módulo ya diseñado en tpp-web-base-ux, usando tpp-web-persona como base (config, core, shared, environments, error-pages). Aplana el módulo en src/app (views, components, core), monta sus rutas bajo new-core/<área>/<página> con AuthGuard, fija el puerto, trae las dependencias de shared/core y verifica build y tests. Uso: /tpp:front-nuevo-ux <ruta-módulo-ux> <ruta new-core> <puerto> [ruta-base].
argument-hint: "<ruta-módulo-ux> <ruta new-core> <puerto> [ruta-base]"
disable-model-invocation: true
---

# Microfrontend nuevo desde un módulo de UX

Argumentos recibidos: `$ARGUMENTS`

| Argumento | Ejemplo | Uso |
|---|---|---|
| `<ruta-módulo-ux>` | `C:\...\UX\tpp-web-base-ux\src\app\modules\seguimiento-importacion` | Módulo de origen. La raíz de `tpp-web-base-ux` es la carpeta que contiene `src\app\modules`. |
| `<ruta new-core>` | `new-core/documentacion/seguimiento-importacion` | Ruta donde se montan las vistas. |
| `<puerto>` | `4412` | Script `start` y `serve.options.port`. |
| `[ruta-base]` | `C:\...\Maestras\tpp-web-persona` | Proyecto base. Si no se indica, busca `Maestras\tpp-web-persona` subiendo desde el repo actual; si no lo encuentras, pregunta. |

Nombres que se derivan de la **carpeta del repo actual** (no los inventes):

- **Nombre del proyecto** (`package.json`, `angular.json`, `sonar-project.properties`, `app.component*`): la carpeta con `_` → `-` (p. ej. `tpp-web-documentacion-seguimiento_importacion` → `tpp-web-documentacion-seguimiento-importacion`).
- **`baseHref`** en todas las configuraciones de `angular.json`: `/b2s/<carpeta-exacta>/browser/` (conserva el `_`). Debe coincidir con la URL `bts_*` que el portal usa en dev/qa/preprd/prod.

Si falta un argumento o el repo actual no está vacío (salvo `.git`, `README`, `index.html`), pregunta antes de copiar.

## Pasos

1. **BASE**: copia la estructura de `[ruta-base]` (config, `core`, `shared`, `environments`, `modules/error-pages`) **sin** sus módulos funcionales ni `node_modules`, `dist`, `coverage`, `.angular`, `.git`. Renombra el proyecto en todos los archivos con el nombre derivado.
2. **MÓDULO**: aplana `<ruta-módulo-ux>` en `src/app`. Es un microfrontend: **no** va dentro de `modules/`.
   - `views/*` → `src/app/views/`
   - `components/*` → `src/app/components/` (sin subcarpeta del módulo)
   - `core/models/*` → `src/app/core/models/`
   - `core/utils/*` → `src/app/core/utils/`
   - No copies el `*.routes.ts` del módulo: sus rutas van directo en `app.routes.ts`.
   - Corrige los imports relativos que cambien de profundidad.
3. **RUTEO**: monta las vistas del módulo bajo `<ruta new-core>` con `loadComponent`, protegidas con `AuthGuard` (vacío → la vista principal, p. ej. `visor`). La raíz `''` redirige ahí; conserva `unauthorized`, `not-found` y `**`. Actualiza los `routerLink`/`navigate` absolutos a la nueva ruta.
4. **PUERTO**: `<puerto>` en el script `start` (`ng serve --port <puerto>`) y en `serve.options.port` de `angular.json`.
5. **DEPENDENCIAS**: trae de `tpp-web-base-ux` los componentes, pipes, modelos y módulos de `shared` y `core` que use el módulo, incluidas las dependencias transitivas. Si ya existen en la base y son distintos, usa la versión de UX. Agrega a `package.json` los paquetes que falten.
6. **VERIFICACIÓN**: `npm ci`, `ng build` (local y producción) y `ng test --watch=false --browsers=ChromeHeadless`. Adapta los specs heredados (p. ej. `app.routes.spec.ts`) a la nueva ruta. Todo en verde antes de entregar.
7. **No hagas commit** ni push.

## Entrega

- Árbol final de `src/app`.
- Rutas resultantes y puerto.
- Resultado real de build y tests.
- Pendientes, por ejemplo:
  - `sonar.login` heredado en `sonar-project.properties`: debe salir del repo (skill `tpp:seguridad-dependencias`).
  - Claves de `environment*.ts` heredadas de la base que el nuevo front no usa.
- Siguiente paso: registrar el menú en el portal con `/tpp:menu-nuevo-front <ruta new-core> <idMenu> <puerto>`.
