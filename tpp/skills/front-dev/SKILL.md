---
name: front-dev
description: Desarrollo en fronts Angular de TPP ya existentes (repos tpp-web-*, Angular 21 + PrimeNG 21 + Tailwind). Úsala para crear o cambiar pantallas (tabla, filtros, buscador, modales), servicios e interfaces que consumen un controller, componentes, modales o filtros, ampliar una pantalla existente, escribir o corregir tests, o migrar un front a Angular 21. No crea proyectos nuevos (para eso /tpp:front-nuevo o /tpp:front-nuevo-ux).
---

# Desarrollo front TPP (`tpp-web-*`)

Elige la guía según la tarea y **léela completa antes de escribir código**. Todas están en `references/`.

| Tarea | Guía |
|---|---|
| Pantalla nueva (tabla, filtros, buscador, modales) | [references/front-pantalla.md](references/front-pantalla.md) |
| Servicio + interfaces + spec para consumir un controller | [references/front-servicio.md](references/front-servicio.md) |
| Componente / modal / filtro nuevo | [references/front-componente.md](references/front-componente.md) |
| Modificar o ampliar una pantalla existente | [references/front-feature.md](references/front-feature.md) |
| Tests y trampas conocidas | [references/front-tests.md](references/front-tests.md) |
| Migrar un front a Angular 21 | [references/front-migracion.md](references/front-migracion.md) |

## Stack de pruebas y estilos

- **Repo existente**: respeta su stack (Karma/Jasmine + Tailwind 3 en la mayoría de microfrontends del portal). No lo migres a Vitest ni a Tailwind 4 salvo que lo pidan.
- **Proyecto nuevo**: estándar Tailwind 4 + Vitest (ver `/tpp:front-nuevo`).

## Microfrontends del portal (`tpp-web-core`)

- Estructura **plana** en `src/app`: `views/`, `components/`, `core/models`, `core/utils`, `shared/`. Nada de `modules/<funcionalidad>/` (solo `modules/error-pages`).
- Rutas en `app.routes.ts` bajo `new-core/<área>/<página>`, protegidas con `AuthGuard`, con `withHashLocation()`.
- `baseHref` = `/b2s/<carpeta-del-repo>/browser/` (el nombre exacto de la carpeta, con `_` si lo tiene). Es la URL que el portal usa en `bts_*`.
- Para registrar el menú en el portal: `/tpp:menu-nuevo-front`.

## Tareas que cruzan back y front

Orden: 1) leer el SP y el contrato (skill `tpp:back-dev`), 2) implementar y probar el back, 3) servicio + interfaces con los nombres JSON reales (front-servicio), 4) pantalla o componente, 5) tests de ambos lados. Si el front consume un ms nuevo, agrega su URL en **todos** los `environment*.ts`.

## Reglas comunes

1. **Referencia primero**: abre una pantalla hermana del MISMO repo y copia su estilo (nombres, imports, estructura). Repos de referencia: `tpp-web-mantenimiento_placa_flota`, `tpp-web-checker_balancero`, `tpp-web-ingreso_vehicular`.
2. **El contrato manda**: nombres JSON, rutas y tipos salen del código real del back, no de suposiciones. Si algo es ambiguo o parece un bug, dilo en vez de corregirlo en silencio.
3. **Ediciones**: los fuentes suelen ser CRLF. Al reemplazar con scripts, comprueba cuántas coincidencias hay (un `replace` global ya rompió otro componente).
4. **Verifica**: specs afectados en headless y `ng build` si tocaste rutas/imports. Reporta fallos nuevos separados de los que ya existían.
5. **Calidad**: sigue la skill `tpp:sonar` (cobertura ≥ 85 % del código nuevo, duplicación ≤ 3 %).
6. **Alcance y seguridad**: no hagas commit, push ni `git init` sin que lo pidan; no inventes URLs ni claves (deja `TODO` y pregunta); no cambies el `environment.ts` local salvo para agregar la clave que necesitas.
7. **Entrega**: resumen corto de qué se creó/cambió, supuestos, resultado de tests y pendientes.
