---
name: canalizacion-aws
description: Cómo son y por qué fallan las canalizaciones de TPP en AWS CodeBuild/CodePipeline para fronts Angular (S3 por ambiente) y backs Java (imagen en ECR + ECS): buildspec.yaml, buildspec-sonar.yaml y buildspec-stage.yaml, scripts npm que exige (build:dev/qa/preprd/prod, test), Node 22, npm ci con el lock, Sonar con token por variable, Dependency-Check, Trivy sobre la imagen, variables desde SSM, flags de compilación por ambiente. Úsala cuando la canalización reprueba, al preparar un repo nuevo para que despliegue, al tocar buildspec, package.json, angular.json, environments o Dockerfile, o cuando un log de CodeBuild aparece en la conversación.
---

# Canalizaciones TPP (AWS CodeBuild)

## Front Angular (p. ej. `tpp-web-core-mytpp`)

| Archivo | Qué hace |
| --- | --- |
| `buildspec.yaml` | `runtime-versions: nodejs: 22` → `npm ci` (usa `package-lock.json`) → `npm run build:${BUILD} -- --output-path=dist/${BUILD}` → sube `dist/` a `s3://tpp-tmp/${ID_PIPELINE}/${CARPRTA_DIST}/dist/` |
| `buildspec-sonar.yaml` | Node 22 → `npm install -g sonarqube-scanner@3.3.0` → `npm run build` → `npm run test` → `sonar-scanner -Dsonar.token=$SONAR_TOKEN -Dsonar.projectKey=$REPO_NAME -Dsonar.javascript.lcov.reportPaths=coverage/lcov.info` |
| `buildspec-stage.yaml` | Solo **copia** lo ya compilado de `tpp-tmp` al bucket del ambiente (`aws s3 sync … s3://${BUCKET}/${CARPRTA_DIST}/`). No compila |

Consecuencias para el código:

- `package.json` debe tener `build`, `build:dev`, `build:qa`, `build:preprd`, `build:prod` (con sus
  `configurations` en `angular.json` y `fileReplacements` de `environment.<amb>.ts`) y `test`.
- `npm test` debe terminar con exit 0 **y** dejar `coverage/lcov.info`. La canalización puede mandar opciones de
  Karma (`--watch=false --browsers=HeadlessChrome --code-coverage`): con Vitest se usa el script
  `node scripts/pruebas.mjs` (plantilla del plugin tpp) que las ignora y copia el lcov.
- Si `vitest-base.config.ts` tiene `thresholds.perFile` (90 % de líneas por archivo), `npm test` sale con 1 aunque
  todas las pruebas pasen: mirar siempre el exit code y las líneas `ERROR: Coverage`.
- `environment.*.ts` se fijan **al compilar**: un flag (p. ej. `validarToken`) cambia solo volviendo a correr
  `buildspec.yaml`; en stage no se puede cambiar.
- `npm ci` falla si `package.json` y `package-lock.json` no coinciden: regenerar el lock con `npm install` y subirlo.
- `npm install --legacy-peer-deps` solo para migraciones de librerías viejas que no declaran la versión de Angular; no
  dejarlo como solución permanente.

## Back Java (p. ej. `tpp-ms-sop-gestion_seguridad`)

| Paso | Detalle |
| --- | --- |
| Variables | `aws ssm get-parameter --with-decryption --name <clave>` para usuarios, claves e IPs por ambiente |
| Compilación | `./gradlew assemble` (runtime `corretto17` en el buildspec actual; el toolchain de Gradle pide Java 21) |
| Imagen | Descarga `Dockerfile_17` y `yaml-to-env` de `s3://tpp-devops`, arma el `.env` desde `application.yaml`, `docker build` y `push` a ECR |
| Trivy | `trivy image --exit-code 1 --severity CRITICAL,HIGH --ignore-unfixed <imagen>`: escanea las librerías del `app.jar` |
| Despliegue | `imagedefinitions*.json` para ECS (QA, PRD) |

- Si se compila con Java 21, **verificar que la imagen base del Dockerfile que usa la canalización también sea Java
  21** (el nombre `Dockerfile_17` sugiere 17; un jar de Java 21 no corre en Java 17: `UnsupportedClassVersionError`).
- Trivy reprueba por librerías del jar: subir versiones en `ext` del `build.gradle` (skill
  `tpp:seguridad-dependencias`) y verificar con `unzip -l build/libs/app.jar`.
- Si el SP o la columna nueva no existen en el ambiente, el endpoint responde 500: el script SQL va **antes** que el
  despliegue del microservicio.

## Seguridad (SCA y secretos)

- OWASP Dependency-Check reprueba con cualquier CVE CRITICAL/HIGH: overrides de npm o versiones en Gradle.
  - **Sus supresiones son por CVE**, no por paquete: `s3://tpp-devops/buildspec/devsecops/frontend-2026-tpp/analisis-sca/dependency-check-suppressions.xml` (7 reglas en dic-2026; la de `undici` solo cubre `CVE-2026-19534`). Un paquete suprimido en `npm audit` reprueba igual aquí con cualquier CVE nuevo.
  - Ejemplo ya visto (dic-2026): `undici` 7.29.1 pasó `npm audit` (paquete suprimido) y reprobó Dependency-Check con 6 CVE HIGH (corregidos en 7.30.4). Se corrigió con la override `"undici": "^7.30.5"`.
- **npm audit (fronts):** la canalización corre `npm audit --omit=dev --audit-level=high` y reprueba con cualquier advisory HIGH o CRITICAL no suprimido (en el log aparece `[BLOQUEA]`).
  - **Supresiones vigentes** (dic-2026): paquetes `braces`, `http-cache-semantics`, `brace-expansion` y `undici`, y el advisory `GHSA-fc5q-39xc-vjpf`. Se configuran en CodeBuild, no en el `buildspec` del repo: si el log muestra otra lista, actualiza esta.
  - **Se revisa siempre:** un advisory nuevo puede reprobar un repo que no cambió ninguna dependencia, porque la versión ya estaba en el lock.
  - **Cómo corregir:** agrega una override en `package.json` con la versión corregida (ver `tpp:seguridad-dependencias`), ejecuta `npm install` para regenerar el lock y vuelve a correr `npm audit`.
- `SONAR_TOKEN` y `SONAR_URL` son variables de la canalización: **nunca** `sonar.login=` en
  `sonar-project.properties` (si está, rotarlo).
- Trivy también busca secretos en la imagen (`[secret] Secret scanning is enabled`): nada de `.env`, `.pem` ni
  credenciales dentro del jar o de la imagen.

## Cómo leer un log de CodeBuild rápido (ahorra tokens)

1. Buscar la **primera** línea con `ERROR`, `FAILED`, `exit status`, `Total: … (HIGH: n, CRITICAL: n)` o
   `Quality Gate`. Lo de antes suele ser ruido.
2. Identificar la fase (`INSTALL`, `PRE_BUILD`, `BUILD`, `POST_BUILD`) y el comando que falló.
3. Clasificar: dependencia vulnerable (Trivy/Dependency-Check) → versión; prueba o cobertura → `npm test`/JaCoCo
   local; compilación → mismo comando local; permisos/SSM/ECR → infraestructura (avisar, no tocar código).
4. Reproducir en local con el mismo comando antes de cambiar nada.
