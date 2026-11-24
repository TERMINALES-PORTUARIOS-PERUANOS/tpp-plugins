# Migración a Angular 21 (receta TPP)

Referencia viva: `tpp-web-checker_balancero`. Migrado antes: `tpp-web-ingreso_vehicular`.

## Pasos

1. **package.json** copiando versiones del checker: `@angular/* ^21.2.x`, `primeng ^21.1.x`, `@primeng/themes ^21.0.x`, `typescript ~5.9.x`, `tailwindcss 3.4.x`, bloque `overrides` (postcss/undici). `tpp-lib-refresh` debe apuntar a `#v3.0.0` (compatible con Angular 21). Quita `karma-coverage-istanbul-reporter` (y de `karma.conf.js`).
2. **Tailwind**: Angular solo detecta `tailwindcss` v3; no hace falta `@tailwindcss/postcss`.
3. **PrimeNG 21**: `primeng/dropdown` ya no existe → `primeng/select`; `primeng/steps` sí. En `theme.ts`, `formField.paddingX/paddingY/sm/lg` van en `semantic.formField`, no en `colorScheme.light.formField` (error TS2353): copia el `theme.ts` del checker.
4. **app.config.ts**: quita `provideAnimationsAsync` (PrimeNG 21 no usa `@angular/animations`).
5. **Tests** al estilo del checker (ver `front-tests.md`). Los `p-dialog` renderizan un `p-button` de cierre en el header.
6. **Instalar y validar**: `npm install` (o `npm ci` si hay lock coherente), `npx ng build`, luego los specs. `.browserslistrc` con Safari 15 solo da warning.
7. Reporta versiones finales, warnings que quedan y specs fallando (separando previos).

## Cuidado

- No cambies `environment*.ts` salvo petición (URLs locales del dev).
- Si un paquete interno (`tpp-lib-refresh`) falla al instalar, no lo sustituyas: reporta el error y la versión/tag que se intentó.
- No hagas commit salvo petición.
