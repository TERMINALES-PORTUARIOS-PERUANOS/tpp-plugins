---
name: back-dev
description: Desarrollo en microservicios Java de TPP (repos tpp-ms-*, Java 21, Spring Boot 3.5, Gradle, MyBatis + SQL Server). Úsala para implementar un stored procedure como endpoint, crear un módulo CRUD (obtener/listar/agregar/modificar), escribir tests de controller/service/mapper, o revisar convenciones (paquetes, respuesta Resultado<T>/ApiResponse<T>, excepciones, TimeLogger, application.yaml con variables de entorno, CORS, Dockerfile). No crea repos nuevos (para eso /tpp:back-nuevo o /tpp:back-nuevo-copia).
---

# Desarrollo back TPP (`tpp-ms-*`)

Elige la guía según la tarea y **léela completa antes de escribir código**. Todas están en `references/`.

| Tarea | Guía |
|---|---|
| Convenciones generales (repo nuevo vs existente, capas, respuesta, excepciones, CORS, configuración) | [references/convenciones-spring.md](references/convenciones-spring.md) (+ [project-config.md](references/project-config.md)) |
| Un endpoint de consulta/listado a partir de un SP | [references/back-endpoint.md](references/back-endpoint.md) (+ [back-plantillas.md](references/back-plantillas.md)) |
| Módulo completo: obtener / listar / agregar / modificar, con sus SPs | [references/back-modulo.md](references/back-modulo.md) |
| Tests (service, controller, mapper, modelo, OpenAPI), cobertura | [references/back-tests.md](references/back-tests.md) |
| Prueba del mapper MyBatis sin BD | [plantillas/test/SolucionMapperTest.java](plantillas/test/SolucionMapperTest.java) |

Skills relacionadas: `tpp:bd-sql` (SPs, scripts SQL, estándar de BD), `tpp:sonar` (Quality Gate, reglas de modelos y duplicación), `tpp:seguridad-dependencias` (versiones parchadas en `ext`), `tpp:canalizacion-aws` (buildspec), `tpp:postman` (colección y ENDPOINTS.md, solo a petición).

## Regla 1: ¿repo existente?

Imita el estilo del repo aunque difiera de las convenciones para proyectos nuevos: la mayoría usa `com.tpp.ms`, `Resultado<T>` con `codigo/mensaje/datos`, `TimeLogger.startAuditLog/endAuditLog`, MyBatis con `@Select("EXEC …")`. No reestructures ni renombres lo que ya está: solo lo nuevo, consistente con lo vecino.

## Reglas comunes

1. **Referencia primero**: abre un controller/mapper hermano del MISMO repo. Repos de referencia: `tpp-ms-neg-mge_maestra`, `tpp-ms-neg-ingreso_vehicular`, `tpp-ms-sop-commandcenter_data`.
2. **El contrato manda**: nombres JSON, rutas y tipos salen del SP real. Si el SP tiene algo ambiguo o que parece un bug (comas, columnas repetidas, tipos), dilo en vez de corregirlo en silencio.
3. **Una llamada a BD por endpoint** siempre que se pueda (API Gateway corta a los 29 s).
4. **Ediciones**: los fuentes suelen ser CRLF. Para Java largo usa la herramienta Write o scripts Python (los heredocs de bash fallan).
5. **Verifica**: `./gradlew test` (en Windows, si falla por loopback: `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/tmp/udsock`). Reporta fallos nuevos separados de los que ya existían.
6. **Alcance y seguridad**: no hagas commit ni push sin que lo pidan; no inventes URLs, claves ni cadenas de conexión (deja `TODO` y pregunta); credenciales solo por variables de entorno.
7. **Entrega**: resumen corto de endpoints creados/cambiados, supuestos, resultado de tests y pendientes. Si un front consume el endpoint, la URL exacta y que se agregue en **todos** los `environment*.ts`.
