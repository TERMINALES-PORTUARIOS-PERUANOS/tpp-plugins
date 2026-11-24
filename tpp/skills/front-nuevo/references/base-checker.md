# Frontend nuevo TPP

Referencia: `tpp-web-checker_balancero` (Angular 21, migrado como modelo) y `tpp-web-mantenimiento_placa_flota`. Receta de versiones: skill `tpp:front-dev` (`references/front-migracion.md`). Pantallas: skill `tpp:front-dev` (`references/front-pantalla.md`).

## Qué copiar (sin `node_modules`, `.angular`, `dist`, `coverage`, `.git`)

- Raíz: `package.json`, `package-lock.json` (o regenerarlo), `angular.json`, `tsconfig*.json` (paths `@core/* @shared/* @env/*`), `tailwind.config.js`, `karma.conf.js`, `sonar-project.properties`, `buildspec*.yaml` si existen, `.gitignore`, `.browserslistrc`.
- `src/index.html` (con el `#global-spinner` y `#app-root-container` que usa el `AuthGuard`), `main.ts`, `styles.css`, `assets/`.
- `src/app/`: `app.component.*`, `app.config.ts`, `app.routes.ts`, `theme.ts`, `core/guards/auth.guard.ts`, `core/models/usuario.ts`, `services/auth.service.ts`, `services/correo.service.ts` (si aplica), `components/pages/{401,404,500}`, `shared/` (`primeng-shared.module.ts`, `components/table-empty`, `table-loading`, `buscador`, `header`, `icons`, `utils/estado.ts`).
- `src/environments/`: `environment.ts` + `.dev/.qa/.prod/.preprd` (el `angular.json` los intercambia con `fileReplacements`).

## Ajustes obligatorios

1. `package.json` → `name`; `angular.json` → nombre de proyecto, `outputPath`, `baseHref` si lo usa; `sonar-project.properties` → `sonar.projectKey/projectName`.
2. `app.routes.ts`: deja `''→visor`, `bts/<slug>` e `inicio/bts/<slug>` (rutas con las que el portal embebe), `not-found`, `unauthorized`, `**`, y **una sola pantalla de ejemplo** (con `canActivate: [AuthGuard]`).
3. `environment*.ts`: deja solo las claves que el nuevo front usará (`port_credenciales`, `key_token`, `utilidades`, URL del ms propio…). **No copies URLs/credenciales de otro proyecto sin confirmar**; `environment.ts` apunta a local/qa según el repo plantilla: pregunta.
4. `app.config.ts`: mantiene `provideRouter(... withHashLocation())`, `providePrimeNG` con `themeTpp` y `cssLayer` (`tailwind-base, primeng, tailwind-utilities`), `TppLibRefreshModule.forRoot({ url: environment.port_credenciales })` y el interceptor que excluye `/public-api` y `/login`. En PrimeNG 21 se prescinde de `provideAnimationsAsync` salvo que el repo plantilla lo conserve con `// NOSONAR`: sigue a la plantilla.
5. `tpp-lib-refresh` apunta a `#v3.0.0`.
6. `npm install` → `npx ng build` → `npx ng test --watch=false --browsers=ChromeHeadless` (ver skill `tpp:front-dev`, `references/front-tests.md`) → todo verde antes de entregar.

## Entrega

Árbol resultante, claves de environment pendientes de completar, comando para levantar (`npx ng serve`), versiones instaladas y advertencias (p. ej. Safari 15 en `.browserslistrc`). No hagas `git init`/commit/push sin que lo pidan.
