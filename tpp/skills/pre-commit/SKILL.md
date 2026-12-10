---
name: pre-commit
description: Revisión previa al commit en un repo TPP (front o back) sobre los cambios pendientes, aplicando las skills tpp:sonar, tpp:seguridad-dependencias y tpp:canalizacion-aws. Corre pruebas y cobertura de lo tocado, busca patrones prohibidos y secretos, revisa dependencias y archivos de la canalización, comprueba que la rama esté al día con el remoto (pull --rebase previa confirmación), y entrega un veredicto "listo / no listo". No hace commit. Uso: /tpp:pre-commit [archivos o carpeta].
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

## 2. Al día con el remoto (antes de revisar)

Va primero para que las pruebas corran una sola vez, sobre el código que se va a commitear, y para detectar conflictos antes de gastar minutos en la revisión.

1. `git fetch` y revisa la rama de seguimiento con `git rev-list --left-right --count HEAD...@{u}`.
   - Si la rama no tiene upstream, márcalo N/A.
   - Si no hay conexión o pide credenciales, márcalo ❌ con el motivo.
2. **Al día** (0 commits por detrás): ✅.
3. **Por detrás**:
   - Muestra los commits remotos (`git log --oneline HEAD..@{u}`).
   - Muestra qué archivos traen que también modificaste tú (`git diff --name-only HEAD...@{u}`, cruzado con el alcance).
   - **Pregunta** antes de bajarlos con `git pull --rebase --autostash`. Si el usuario no quiere, marca ❌ y sigue con la revisión.
4. Si el pull deja conflictos, **no los resuelvas solo**: lista los archivos en conflicto, marca ❌, entrega el veredicto NO LISTO y detente.
5. **Por delante con commits locales sin subir**: solo infórmalo. No hagas push.

## 3. Calidad: `tpp:sonar`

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

## 4. Seguridad: `tpp:seguridad-dependencias`

Sigue su «Checklist rápido»:

- **Secretos:** grep sobre lo modificado de `sonar.login=`, `password`, `secret`, `token`, `apiKey` con valores reales, y de cadenas de conexión con usuario o clave.
- **Front — auditoría de dependencias:** córrela en **todo** front, **siempre**, aunque no haya cambiado ninguna dependencia: un advisory nuevo puede volver vulnerable una versión que ya estaba en el lock. Usa el mismo quality gate de la canalización (detalle y supresiones vigentes en `tpp:canalizacion-aws`, sección «Seguridad»):
  1. Corre `npm audit --omit=dev --audit-level=high --json`.
  2. Descarta los advisories suprimidos por la canalización.
  3. Cualquier advisory HIGH o CRITICAL restante es `[BLOQUEA]`: marca ❌, indica el paquete, el advisory y la versión que lo corrige, y el veredicto es **NO LISTO**.
  4. **Suprimido no es aprobado:** las supresiones por paquete solo valen para `npm audit`. La etapa OWASP Dependency-Check de la canalización suprime por **CVE**, así que un HIGH o CRITICAL que descartaste en el paso 2 la reprueba igual. Por eso, si ese HIGH o CRITICAL tiene versión corregida (`fixAvailable` no es `false`) y la versión del lock está en el rango vulnerable (`npm ls <paquete> --all`), es `[BLOQUEA Dependency-Check]`: marca ❌, indica la versión instalada y la corregida, propón subir la override y el veredicto es **NO LISTO**. Solo queda ✅ si el advisory no tiene versión corregida.

  `npm ls` solo comprueba que el lock esté sincronizado; **no** reemplaza a `npm audit`. Si `npm audit` no se pudo correr (por ejemplo, sin conexión), marca ❌ con el motivo, nunca ✅.
- **Front — lock:** si cambió `package.json` o `package-lock.json`, revisa también que el lock esté sincronizado (`npm ci --dry-run` o `npm ls`) y que las overrides vigentes sigan.
- **Back:** revisa **siempre** que las versiones parchadas de `ext` en `build.gradle` no sean menores que las vigentes de `tpp:seguridad-dependencias`, aunque no hayas cambiado `build.gradle`.

## 5. Canalización: `tpp:canalizacion-aws`

Solo si se tocaron `package.json`, `angular.json`, `environment*.ts`, `buildspec*.yaml`, `build.gradle`, `application.yaml` o `Dockerfile`:

- **Scripts npm:** siguen existiendo los que exige la canalización (`build:dev`, `build:qa`, `build:preprd`, `build:prod`, `test`).
- **Environments:** una clave nueva está en **todos** los `environment*.ts`.
- **`application.yaml`:** valores sensibles por `${VARIABLE}`.
- **`buildspec`:** no tiene token de Sonar ni secretos escritos.

## 6. Fetch final

La revisión puede tardar varios minutos. Haz `git fetch` otra vez:

- Si llegaron commits nuevos a la rama remota, **solo avísalo** en el veredicto.
- No hagas un nuevo pull ni repitas las pruebas.

## 7. Veredicto

| Revisión | Resultado | Detalle |
|---|---|---|
| Pruebas y build | ✅ / ❌ | n.º de pruebas, exit code |
| Cobertura de lo tocado | ✅ / ❌ | archivos y líneas sin cubrir |
| Patrones prohibidos y duplicación | ✅ / ❌ | archivo:línea |
| Secretos | ✅ / ❌ | archivo:línea (no repitas el valor) |
| Dependencias | ✅ / ❌ / N/A | |
| Canalización | ✅ / ❌ / N/A | |
| Al día con el remoto | ✅ / ❌ / N/A | commits por detrás/delante, conflictos, commits nuevos en el fetch final |

Cierra con **LISTO PARA COMMIT** o **NO LISTO**, y la lista de lo que hay que corregir.

- Informa solo resultados reales: si algo no se pudo correr, márcalo ❌ con el motivo, nunca ✅.
- No corrijas nada sin preguntar.
- No hagas commit.
