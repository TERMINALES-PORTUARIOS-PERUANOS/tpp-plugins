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

  5. **Dependency-Check local (obligatorio en todo front):** `npm audit` **no ve** los CVE nuevos de la base NVD que sí usa la canalización (caso dic-2026: `undici` pasó `npm audit` y reprobó con 7 HIGH). Corre la misma etapa antes de dar ✅:
     1. **Requisitos:** AWS CLI con credenciales que lean `s3://tpp-devops`, Java 17+, `jq` o Python, y `node_modules` instalado (`npm ci`, igual que la canalización). Si falta algo, no improvises: ve a «Si no se puede correr».
     2. **Herramienta** (una sola vez; versión de la canalización, hoy 12.2.2): descarga `https://github.com/dependency-check/DependencyCheck/releases/download/v12.2.2/dependency-check-12.2.2-release.zip` y descomprímela en `~/.cache/tpp/dependency-check`. Si la canalización usa otra versión, usa esa (míralo en el `buildspec` de CodeBuild o en `tpp:canalizacion-aws`).
     3. **BD de vulnerabilidades** (la central, nunca la del NVD):
        `aws s3 cp s3://tpp-devops/dependency-check-db/odc-data-12.2.2.tar.gz <tmp>` y descomprímela en una carpeta temporal.
        Comprueba su edad con `aws s3api head-object --bucket tpp-devops --key dependency-check-db/odc-data-12.2.2.tar.gz --query LastModified`: si pasa de 72 h, la canalización también reprobaría; avísalo.
     4. **Supresiones:** `aws s3 cp s3://tpp-devops/buildspec/devsecops/frontend-2026-tpp/analisis-sca/dependency-check-suppressions.xml <tmp>/dc-suppressions.xml`.
     5. **Escaneo** (mismos parámetros que la canalización):
        `dependency-check --scan . --format JSON --out <tmp>/reports --project <repo> --data <tmp>/data --noupdate --suppression <tmp>/dc-suppressions.xml --disableAssembly --exclude "**/dist/**" --exclude "**/coverage/**"`
        En Windows usa `dependency-check.bat`. Escribe los reportes fuera del repo para no ensuciar el `git status`.
     6. **Resultado:** cuenta `CRITICAL` y `HIGH` en `dependency-check-report.json` (`.dependencies[].vulnerabilities[].severity`). Con cualquiera > 0 marca ❌ `[BLOQUEA Dependency-Check]`, lista paquete, versión instalada, CVE y versión corregida, y el veredicto es **NO LISTO**. Con 0 y la BD vigente, ✅.
     7. **Si no se puede correr** (sin credenciales, sin Java, sin red, BD de más de 72 h): marca la fila Dependencias con ⚠️ «npm audit OK; Dependency-Check NO verificado: <motivo>». **Nunca ✅.** Dilo en el veredicto como riesgo de que la canalización reprueba.
     - **Back:** la canalización de los backs también lo corre; si el `buildspec` del repo trae la ruta de supresiones, aplica los mismos pasos con `--scan .` sobre el repo. Si no la trae, ⚠️ no verificado.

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
| Dependencias | ✅ / ⚠️ / ❌ / N/A | `npm audit` y Dependency-Check local; ⚠️ si este último no se pudo correr (nunca ✅) |
| Canalización | ✅ / ❌ / N/A | |
| Al día con el remoto | ✅ / ❌ / N/A | commits por detrás/delante, conflictos, commits nuevos en el fetch final |

Cierra con **LISTO PARA COMMIT** o **NO LISTO**, y la lista de lo que hay que corregir.

- Informa solo resultados reales: si algo no se pudo correr, márcalo ❌ con el motivo, nunca ✅.
- No corrijas nada sin preguntar.
- No hagas commit.
