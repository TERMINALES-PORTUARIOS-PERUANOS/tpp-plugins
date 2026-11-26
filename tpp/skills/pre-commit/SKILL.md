---
name: pre-commit
description: Revisión previa al commit en un repo TPP (front o back) sobre los cambios pendientes, aplicando las skills tpp:sonar, tpp:seguridad-dependencias y tpp:canalizacion-aws. Corre pruebas y cobertura de lo tocado, busca patrones prohibidos y secretos, revisa dependencias y archivos de la canalización, y entrega un veredicto "listo / no listo". No hace commit. Uso: /tpp:pre-commit [archivos o carpeta].
argument-hint: "[archivos o carpeta]"
disable-model-invocation: true
---

# Revisión antes de commitear

Argumentos recibidos: `$ARGUMENTS` (opcional). Si vienen archivos o una carpeta, revisa solo eso. Si no, revisa los cambios pendientes: `git diff --name-only HEAD` más los archivos nuevos de `git status --porcelain`.

**Antes de empezar, carga y sigue estas tres skills:** `tpp:sonar`, `tpp:seguridad-dependencias` y `tpp:canalizacion-aws`. Esta skill solo ordena sus verificaciones; el detalle de cada regla está en ellas.

Si no hay cambios pendientes, dilo y termina.

## 1. Alcance

- Lista los archivos a revisar y detecta el tipo de repo: front (`angular.json`) o back (`build.gradle`).
- Ignora lo generado: `dist/`, `build/`, `coverage/`, `node_modules/`, `.angular/`.

## 2. Calidad: `tpp:sonar`

Sigue la sección «Verificación antes de decir "listo"»:

- **Front:**
  - Usa el script `test` del repo: `npm test` si existe; si no, `npx ng test --watch=false --browsers=ChromeHeadless`.
  - Revisa el exit code y que no aparezcan líneas `ERROR: Coverage`.
  - Revisa la cobertura de los archivos tocados en `coverage/**/lcov.info`: sin `DA:n,0` ni `BRDA:…,0`.
  - Corre `npx ng build`.
- **Back:**
  - Corre `./gradlew test jacocoTestReport`.
  - Revisa que los métodos nuevos o tocados tengan `missed="0"` en el XML de JaCoCo.
- **Patrones prohibidos:** búscalos con grep solo sobre lo modificado.
- **Duplicación:** señala bloques copiados entre los archivos tocados (el límite es ≤ 3 %).

## 3. Seguridad: `tpp:seguridad-dependencias`

Sigue su «Checklist rápido»:

- **Secretos:** grep sobre lo modificado de `sonar.login=`, `password`, `secret`, `token`, `apiKey` con valores reales, y de cadenas de conexión con usuario o clave.
- **Front:** si cambió `package.json` o `package-lock.json`, revisa que el lock esté sincronizado (`npm ci --dry-run` o `npm ls`), que las overrides vigentes sigan y que ninguna versión nueva tenga CVE CRITICAL o HIGH conocido.
- **Back:** si cambió `build.gradle`, revisa que las versiones parchadas sigan en `ext`, en un solo lugar.

## 4. Canalización: `tpp:canalizacion-aws`

Solo si se tocaron `package.json`, `angular.json`, `environment*.ts`, `buildspec*.yaml`, `build.gradle`, `application.yaml` o `Dockerfile`:

- **Scripts npm:** siguen existiendo los que exige la canalización (`build:dev`, `build:qa`, `build:preprd`, `build:prod`, `test`).
- **Environments:** una clave nueva está en **todos** los `environment*.ts`.
- **`application.yaml`:** valores sensibles por `${VARIABLE}`.
- **`buildspec`:** no tiene token de Sonar ni secretos escritos.

## 5. Veredicto

| Revisión | Resultado | Detalle |
|---|---|---|
| Pruebas y build | ✅ / ❌ | n.º de pruebas, exit code |
| Cobertura de lo tocado | ✅ / ❌ | archivos y líneas sin cubrir |
| Patrones prohibidos y duplicación | ✅ / ❌ | archivo:línea |
| Secretos | ✅ / ❌ | archivo:línea (no repitas el valor) |
| Dependencias | ✅ / ❌ / N/A | |
| Canalización | ✅ / ❌ / N/A | |

Cierra con **LISTO PARA COMMIT** o **NO LISTO**, y la lista de lo que hay que corregir.

- Informa solo resultados reales: si algo no se pudo correr, márcalo ❌ con el motivo, nunca ✅.
- No corrijas nada sin preguntar.
- No hagas commit.
