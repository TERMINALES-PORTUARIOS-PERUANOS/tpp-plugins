
# Backs Java de TPP

## Regla 1: ¿proyecto nuevo o existente?

- **Existente**: imitar el estilo del repo aunque difiera de lo de abajo (p. ej. `tpp-ms-sop-gestion_seguridad` usa
  `com.tpp.ms`, `Resultado<T>` con `codigo/mensaje/datos`, `TimeLogger.startAuditLog/endAuditLog`, MyBatis con SPs).
  No reestructurar ni renombrar lo que ya está: solo lo nuevo, consistente con lo vecino.
- **Nuevo**: partir del template `C:\Alexis\Proyectos AWS\tpp-spring-boot-template` (prompt `/nuevo-proyecto` de
  Copilot + `.github/instructions/*.instructions.md` por capa). Fuente de verdad: `references/project-config.md`.
  Resumen:

| Tema | Convención para proyectos nuevos |
| --- | --- |
| Nombre | `tpp-<tipo>-<dominio>[-<submodulo>]`, regex `^tpp-(ms-neg|core-app|int-app)-[a-z0-9]+(_[a-z0-9]+)*$` (default `ms-neg`) |
| Paquete | `pe.com.tpp.<dominio>[.<submodulo>]` (no `com.tpp.*`) |
| Versiones | Java 21 (toolchain), Spring Boot 3.5.x, Gradle **Groovy** (`build.gradle`) |
| Datos | `jpa` por defecto; `mybatis` si se reutilizan SPs (lo usual en BD_GEVERANDES); MapStruct solo si se usa |
| BD | SQL Server por defecto; dos datasources → `spring.datasource.primary.*`/`secondary.*` |
| Respuesta | `ApiResponse<T> { code, message, data, timestamp, path }`; `ResponseEntity<ApiResponse<T>>`; errores también `ApiResponse<Void>` |
| Excepciones | `GlobalExceptionHandler` (`@RestControllerAdvice`), `BusinessException` base, `CustomBadRequestException`, `CustomUnprocessableEntityException`; zona `America/Lima` |
| Auditoría | `TimeRecord` + `TimeLoggerAgent` (MDC/UUID) en `util/audit/`, activado por defecto |
| Capas | `config/`, `controller/` (`…Controller`), `service/` + `service/impl/` (`…ServiceImpl`), `repository/` o `mapper/`, `model/entity|request|response/`, `util/` (`Constants`, `ApiResponse`, `exception/`, `audit/`) |
| Config | Un solo `application.yaml`, valores sensibles `${VARIABLE}` documentados en `docs/variables-entorno.md` |
| Docker | `amazoncorretto:21`, copia `app.jar`, `-Duser.timezone=America/Lima`, `-XX:MaxRAMPercentage` (no `-Xmx` fijo) |
| BD (nombres) | Estándar BD TPP: ver skill `tpp:bd-sql` → `references/estandar-bd-tpp.md` |

## Endpoints (ambos casos)

- Ruta `/<recurso>/v1/<acción>`: `listar` (GET), `listar/<filtro>/{valor}` (GET), `obtener/{id}` (GET),
  `agregar` (POST), `modificar` (POST con el id en el body), `eliminar/{id}` (POST), `combo` (GET).
  Context path del microservicio = nombre del repo (`/tpp-ms-sop-gestion_seguridad-v.1.0.0`).
- Un endpoint = una llamada a BD siempre que se pueda. Nada de N llamadas en bucle (API Gateway corta a los 29 s).
- `modificar` recibe el registro completo: si el front solo cambia algunos campos, primero hace `obtener` y reenvía
  todo. Columnas `NOT NULL` (p. ej. `cpcVersion`) deben ir siempre o el SP debe usar `ISNULL(@param, columna)`.
- `agregar` devuelve el id generado (SP con `OUTPUT`).
- Documentar con `@ApiResponse` de springdoc (`/swagger-ui`), y dejar el endpoint en la colección Postman
  (skill `tpp:postman`).
- Usuario de negocio: el `cognito:username` del idToken (el back no confía en un usuario enviado en el body para
  auditoría).

## Seguridad y configuración

- Credenciales y URLs con usuario/clave solo por variables de entorno (en la canalización vienen de AWS SSM y se
  convierten con `yaml-to-env`). Nada en `application.yaml`, `build.gradle`, `sonar-project.properties` ni Postman.
- CORS en una `@Configuration` con los orígenes permitidos por ambiente (no `*` en endpoints que modifican datos).
  Un error de CORS en el navegador con el back "habilitado" suele ser: falta el origen exacto (puerto incluido), el
  preflight `OPTIONS` no está permitido en API Gateway, o la respuesta es un 4xx/5xx sin cabeceras CORS.
- Feature flags del back (p. ej. activar/desactivar una validación): propiedad en `application.yaml` con default
  `${VALIDAR_X:true}` y `@Value`; en el front, los flags son de compilación (ver skill `tpp:canalizacion-aws`).
- Pool Hikari: `maximum-pool-size` acorde al uso; considerar `connection-timeout` < 29 s.

## Pruebas y calidad

- JUnit 5 + Mockito para controller y service impl de todo lo nuevo (JaCoCo excluye `model`, `mapper`, `util`, `dto`,
  `repository`, `exception`). Cobertura ≥ 85 % del código nuevo. Ver skill `tpp:sonar`.
- Prueba sin BD del mapper MyBatis (plantilla `skills/back-dev/plantillas/test/SolucionMapperTest.java` del plugin tpp).
- Versiones parchadas en `ext` (skill `tpp:seguridad-dependencias`): Tomcat 10.1.59, Jackson 2.18.11, Netty
  4.1.136.Final, Spring Framework 6.2.19, Micrometer 1.15.12, Spring Boot 3.5.14.
- Windows: si Gradle falla con "Unable to establish loopback connection":
  `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/tmp/udsock` (carpeta corta que exista).
