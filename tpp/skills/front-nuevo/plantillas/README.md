# Plantillas de código ya probado

Código real de los repos TPP que ya pasó pruebas, Sonar y uso real. **Cópialo y adáptalo** en lugar de escribirlo de cero.

| Carpeta | Origen | Para qué |
| --- | --- | --- |
| `front-base/` | `tpp-web-aplicaciones` | Base de todo front nuevo: tema PrimeNG TPP, estilos, Vitest, script de pruebas para la canalización, Sonar |

## front-base

| Archivo | Destino | Notas |
| --- | --- | --- |
| `src/app/core/tema-tpp.ts` | igual | Preset PrimeNG con la paleta TPP. En `app.config.ts`: `providePrimeNG({ theme: { preset: TemaTpp, options: { darkModeSelector: false, cssLayer: { name: 'primeng', order: 'theme, base, primeng' } } }, ripple: false })` junto con `provideZonelessChangeDetection()` y, en microfrontends embebidos, `provideRouter(routes, withComponentInputBinding(), withHashLocation())` |
| `src/styles.css` | igual | Tailwind 4 + `tailwindcss-primeui`, colores de estado de la guía, `.tarjeta`, tipografía |
| `vitest-base.config.ts` | raíz | `testTimeout` 20 s y **umbral por archivo 90 % de líneas** (`perFile`): `npm test` sale con código 1 aunque todas las pruebas pasen si un archivo no llega |
| `scripts/pruebas.mjs` | raíz/scripts | `package.json` → `"test": "node scripts/pruebas.mjs"`. La canalización manda opciones de Karma: el script las ignora, corre `ng test --watch=false --coverage` y copia el lcov a `coverage/lcov.info`. Cambiar `coverage/<nombre-del-proyecto>/lcov.info` |
| `sonar-project.properties` | raíz | Cambiar `projectKey`/`projectName`. **Sin `sonar.login`**: el token lo pasa la canalización |

En `angular.json` (como en `tpp-web-aplicaciones`):

```json
"test": {
  "builder": "@angular/build:unit-test",
  "options": {
    "buildTarget": "<proyecto>:build:local", "tsConfig": "tsconfig.spec.json", "runner": "vitest", "runnerConfig": true,
    "coverageInclude": ["src/app/**/*.ts"], "coverageReporters": ["lcov", "text-summary"],
    "coverageExclude": ["src/environments/**", "src/main.ts", "src/app/interfaces/**", "**/*.spec.ts", "src/app/testing/**"]
  }
}
```

y `serve.options.port` con un puerto propio (4301 TPP Identity, 4302 Contratos…).
