# Nuevo microservicio TPP

Repo plantilla: `tpp-ms-neg-ingreso_vehicular-v.1.0.0` (Gradle 8.14.3 wrapper, Spring Boot 3.5.x, Java 21, MyBatis, springdoc, Lombok, JaCoCo, H2 en tests, Hikari + SQL Server).

## Pasos

1. **Confirmar el destino** (ruta del repo vacío) y el nombre: `tpp-ms-<tipo>-<nombre>-v.1.0.0`. Si el repo no está vacío, lista y pregunta antes de sobrescribir.
2. **Copiar de la plantilla** (preserva CRLF; usa `cp -r`/`robocopy`, no re-escribas a mano):
   - `build.gradle`, `gradlew`, `gradlew.bat`, `gradle/wrapper/`
   - `.gitignore`, `.gitattributes`, `.trivyignore`
   - `src/main/java/com/tpp/ms/Application.java`
   - `config/SqlServerConfiguration.java`
   - `util/*` (Constants, excepciones `CustomBadRequestException` etc., `ErrorResponseAdvice`, `TimeLogger*`)
   - `src/main/resources/logback.xml`
   - `src/test/resources/*` y los tests base (`ApplicationTests`, tests de `util`)
3. **Ajustar identidad**:
   - `settings.gradle` → `rootProject.name = '<nombre-del-repo>'`
   - `application.yaml` → puerto **libre y distinto** (mira los `application.yaml` de los otros repos), `context-path` = nombre del proyecto, datasource (deja `TODO` si no te dan credenciales; no inventes cadenas de conexión ni claves).
   - Revisa referencias al nombre viejo (`grep -ri ingreso_vehicular`).
4. **Dejar solo un controller de ejemplo** con su service/mapper/test (mismo estilo que skill `tpp:back-dev` (`references/back-endpoint.md`)). Elimina del repo copiado todo lo propio de ingreso (models, mappers, services, lógica de guía/Sitac, etc.).
5. **Compilar y probar**: `./gradlew test` (en línea). Corrige hasta verde.
6. **Entregar**: árbol de carpetas final, puerto/context-path elegidos, y qué falta (datasource, secretos). No hagas commit.

## Notas

- Los front llaman a los ms con `environment.<clave>` = `http://localhost:<puerto>/<context-path>` en local y API Gateway por entorno en dev/qa/prod: si el ms se consumirá desde un front, recuerda las 5 variantes de environment (ver skill `tpp:front-dev`, `references/front-feature.md`).
- Si el primer controller de verdad llega después, usa skill `tpp:back-dev` (`references/back-endpoint.md`) y borra el de ejemplo cuando el usuario lo pida.
