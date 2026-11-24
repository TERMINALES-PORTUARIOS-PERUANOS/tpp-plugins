# Endpoint backend TPP (Spring Boot 3 / Java 21 / MyBatis / SQL Server)

Esta guía es para UN endpoint de consulta/listado a partir de un SP. Para un módulo completo (obtener/listar/agregar/modificar) usa `back-modulo.md`; para tests, `back-tests.md`. Los ejemplos de consumo (curl/Postman) se hacen solo al final y a petición (skill `tpp:postman`).

Plantillas de código listas para copiar: [back-plantillas.md](back-plantillas.md).
Reglas de Sonar y cómo evitar duplicación: skill `tpp:sonar` (`references/back-sonar.md`).

## Flujo (en este orden)

1. **Ubicar el repo y copiar su estilo.** Lee un controller, service y mapper existentes del MISMO repo antes de escribir. Nombres varían: `tpp-ms-neg-ingreso_vehicular` usa `*Api` para controllers; `tpp-ms-sop-commandcenter_data` y `tpp-ms-neg-mge_maestra` usan `*Controller`. Paquete base `com.tpp.ms` (`controller`, `service`, `mapper`, `model`, `dto`, `util`, `config`).
2. **Analizar el SP antes de codificar** y avisar al usuario de lo que encuentres (no lo corrijas en silencio):
   - Comas faltantes entre columnas del SELECT, columnas repetidas (p. ej. `numprec1` duplicado), columnas sin alias que colisionan.
   - Tipos ambiguos (varchar vs int vs fecha): asume `String` y dilo.
   - Parámetros opcionales vs obligatorios (`@p = NULL` por defecto).
   - **BD de origen**: la conexión es `BD_GEVERANDES`; si el SP vive en otra BD (p. ej. Terminal) usa el prefijo `Terminal.dbo.palXxx`. Sin prefijo falla en runtime.
3. **Modelo** (`model/`): campos `private`, nombres camelCase que cumplan `^[a-z][a-zA-Z0-9]*$`, `@JsonProperty("nombreOriginalColumna")` para conservar el JSON del SP, `@Data`. Si dos modelos comparten muchas columnas, crea una clase base abstracta (evita duplicación Sonar > 3 %).
4. **Mapper** (`mapper/`): `@Mapper` + `@Select("EXEC ...")`. Columnas con guion bajo → `@Results(id = "...")` con `@Result(column=, property=)`. Parámetros opcionales → `<script>` con `<if>`/`<trim suffixOverrides=",">`.
5. **DTO de request** (`dto/`) para filtros: `@Data`, fechas como `LocalDate`.
6. **Service**: validaciones de negocio y normalización; lanzar `CustomBadRequestException` (400). Cero lógica en el controller.
7. **Controller**: `@RestController @RequiredArgsConstructor @CrossOrigin @RequestMapping("/v1/<recurso>")`, errores y seguridad Swagger con la anotación compuesta `@RespuestasErrorTpp` (si el repo ya la tiene; si no, créala: ver plantillas). Listados con filtros → `POST /listado` con `@RequestBody(required = false)` (el usuario prefiere POST sobre GET con muchos filtros).
8. **Tests** (obligatorios; el repo exige cobertura ~100 %): service, controller, mapper (reflexión sobre anotaciones), modelo (JSON conserva nombres) y, si hay varios endpoints, `OpenApiDocsTest`.
9. **Verificar**: `./gradlew test` (en línea; `--offline` falla si no hay caché). Reporta "N tests, N passed".
10. **Entregar**: resumen corto + ejemplo de consumo (curl) + hallazgos del SP. No hagas commit salvo que lo pidan.

## Reglas duras

- **Archivos CRLF.** Escribe con la herramienta Write o con scripts Python (`python -I script.py` desde el scratchpad). Los heredocs de bash con Java largo fallan ("unexpected EOF").
- No cambies el contrato JSON de otros endpoints al refactorizar; si cambia un nombre JSON, díselo al usuario.
- Un repo = un puerto y un `context-path` = nombre del proyecto (revisar `application.yaml`).
- Mantén `fecha inicio <= fecha fin`, y valida enumeraciones (p. ej. operación `I`/`E`) en el service.
- Después de refactors de duplicación, vuelve a correr todos los tests: perder un `@JsonProperty` rompe el JSON sin error de compilación.
