---
name: seguridad-dependencias
description: Seguridad de dependencias y de configuración en repos TPP: versiones de stack (Angular 21, Java 21, Spring Boot 3.5), OWASP Dependency-Check en la canalización (cero CVE CRITICAL/HIGH), overrides de npm, versiones parchadas en Gradle y Trivy sobre la imagen, secretos fuera del repo y hallazgos de escáneres DAST (OWASP ZAP). Úsala al crear o copiar un repo, al tocar package.json, package-lock.json, build.gradle, pom.xml o Dockerfile, cuando la canalización reprueba por CVE o Trivy, o al revisar secretos.
---

# Seguridad de dependencias y configuración (TPP)

## Stack vigente (nov-2026) – partir siempre de aquí

| Capa | Versión / librería |
| --- | --- |
| Front | Angular **21.2** (standalone, signals, control flow `@if/@for`), TypeScript 5.9, RxJS 7.8 |
| UI | PrimeNG **21** + `@primeuix/themes` (preset TPP), PrimeIcons 7, Tailwind **4** + `tailwindcss-primeui` |
| Pruebas front | Vitest **4** + jsdom + `@vitest/coverage-v8`, builder `@angular/build:unit-test` |
| Node local | 20.19 o superior (LTS) |
| Back | Java **21** (toolchain de Gradle), Spring Boot **3.5.14**, `io.spring.dependency-management` 1.1.7 |
| Persistencia back | MyBatis Spring Boot 3.0.4 (`@Select("EXEC sp …")` contra SQL Server BD_GEVERANDES) |
| API docs | springdoc-openapi 2.8.6 |
| Calidad back | JaCoCo 0.8.10, plugin `org.sonarqube` 5.1, Lombok |

No bajar versiones mayores para "que compile": si algo no compila con la versión vigente, se adapta el código.

## SCA – OWASP Dependency-Check (fronts y backs)

La canalización reprueba con **cualquier CVE CRITICAL o HIGH**. En front usa `npm ci`, es decir, el
`package-lock.json`.

- Al crear o copiar un front, partir de las `overrides` del repo de referencia más actualizado
  (`generalTPP/tpp-web-core`). Hoy:
  ```json
  "overrides": {
    "piscina": "^5.3.2",
    "@grpc/grpc-js": "^1.14.5",
    "uuid": "^11.1.1",
    "@angular/build": { "undici": "7.30.5" },
    "node-gyp": { "undici": "6.29.2" },
    "webpack-dev-server": "5.2.7"
  }
  ```
- Si aparece un CVE: fijar la versión corregida en `overrides`, regenerar el lock (`npm install`) y verificar con
  `npm ls <paquete>` que quede **solo** la versión corregida. Ejemplo ya visto: `webpack-dev-server` 5.2.7
  (CVE-2026-112085).
- Back Maven/Gradle: fijar la versión corregida en el BOM/`dependencyManagement` o en `ext`.

## Trivy sobre la imagen (backs Java)

`trivy image --severity CRITICAL,HIGH --ignore-unfixed` escanea las librerías dentro de `app.jar`.

- Fijar las versiones parchadas **en un solo lugar** (`ext { set('tomcat.version', …) … }`). Si hay
  `resolutionStrategy.eachDependency`, que lea `project.ext['tomcat.version']` en vez de repetir el literal.
- Jackson: forzar también `com.fasterxml.jackson.core:*` (salvo `jackson-annotations`) con la versión del BOM, porque
  springdoc o el AWS SDK traen 2.17/2.21.
- Elegir la **mayor** "Fixed Version" de la misma línea (Tomcat 10.1.x → la más alta entre todos los CVE).
- Mínimos exigidos (nov-2026): Tomcat **10.1.59**, Jackson **2.18.11**, Netty **4.1.136.Final**, Spring Framework
  **6.2.19**, Micrometer **1.15.12**, Spring Boot **3.5.14** (parcha CVE-2026-40973).
- Verificar antes de entregar:
  ```bash
  ./gradlew dependencies --configuration runtimeClasspath | grep -E "tomcat|jackson"
  unzip -l build/libs/app.jar | grep -E "tomcat-embed-core|jackson-(core|databind)-"
  ```

## Secretos y configuración

- Nada de usuarios, claves, tokens ni cadenas de conexión con credenciales en código, `application.yaml`,
  `environment*.ts`, Postman versionado ni `sonar-project.properties`. El back lee `${DB_USER_EX_ENV}`,
  `${DB_PASSWORD_EX_ENV}`; la canalización obtiene los valores de AWS SSM (`aws ssm get-parameter --with-decryption`).
- El token de Sonar va en una variable de la canalización (`SONAR_TOKEN`), nunca en `sonar.login=` del archivo.
  Si encuentras uno en el repo, avisa al responsable para **rotarlo** (quitarlo del archivo no basta: queda en el
  historial de git).
- En los logs del front nunca va el idToken completo: solo inicio, fin y largo (`tokenOculto`). Los logs de
  diagnóstico se escriben solo fuera de producción (`!environment.produccion`).
- Datos de sesión que viajan entre aplicaciones (idToken, perfiles, nombre) van en el **fragmento** (`#…`), que el
  navegador no envía a ningún servidor ni en el Referer, y se borran de la barra con `history.replaceState`.
- Abrir otra aplicación en pestaña nueva con `opener = null`.

## Escáneres DAST (OWASP ZAP) contra dev

Firmas en los logs del back: `John Doe` en los campos de texto, `10` en los numéricos, URLs
`https://<número>.owasp.org`, `http://www.google.com/` en campos de fecha/id y `<!--#EXEC cmd="ls /"-->`.
No son pruebas del equipo. Consecuencias ya vistas:

- Los `agregar`/`modificar` con datos válidos **llegan a la BD**: quedan registros basura y pueden modificarse
  registros reales (id 10).
- El escaneo agotó el pool de conexiones (Hikari 10/10) y los endpoints respondieron 504 por el límite de 29 s de
  API Gateway.

Recomendación: escanear en un ambiente aislado o con usuario de BD de solo lectura, y coordinar con DevSecOps.
Para que un pool agotado devuelva un error claro y no un 504, considerar
`spring.datasource.hikari.connection-timeout` menor a 29 s y `mybatis.configuration.default-statement-timeout`.

## Checklist rápido

- [ ] `npm ls`/`gradle dependencies` sin versiones vulnerables; overrides o `ext` actualizados.
- [ ] Sin secretos en el diff (`grep -riE "password|secret|token|login=" ` sobre lo modificado).
- [ ] Logs sin tokens ni datos personales completos.
- [ ] Hotspots nuevos justificados con validación real, no solo con `// NOSONAR`.
