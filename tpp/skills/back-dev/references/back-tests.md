# Tests backend TPP

Comando: `./gradlew test` (en línea; `--offline` falla sin caché). Un repo: `gradlew` propio (Gradle 8.14.3). Reporte: `Results: SUCCESS (N tests, N passed…)`.

## Dos generaciones de Spring Boot (cuidado con los imports)

| | Boot 3.5.14 (ingreso, commandcenter) | Boot 4.1.1 (mge_maestra) |
|---|---|---|
| MockMvc | `org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc` | `org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc` |
| Mock de bean | `@MockBean`/`@MockitoBean` según repo | `org.springframework.test.context.bean.override.mockito.MockitoBean` |
| Jackson | `com.fasterxml.jackson.databind.ObjectMapper` | `tools.jackson.databind.ObjectMapper` (anotaciones siguen en `com.fasterxml.jackson.annotation`) |
Antes de copiar un test de otro repo, revisa el `build.gradle` y los imports de un test existente del repo destino.

## Tipos de test y cuándo

1. **Service** — `@ExtendWith(MockitoExtension.class)`, `@Mock` del mapper, `@InjectMocks` del service. Cubre: delegación, normalización de entradas, cada validación (`assertThrows` + `verify(mapper, never())…`), merge de `modificar`, id nulo en `agregar`.
2. **Controller**
   - Sin contexto Spring: `@InjectMocks` + `@Mock` service + `@Mock HttpServletRequest`; llamar al método directo (los métodos pueden ser package-private).
   - Con contexto (estilo maestra): `@SpringBootTest @AutoConfigureMockMvc` + `@MockitoBean` del service; `post(BASE + "/agregar")`, `jsonPath("$.codigo")`. Perfil `test` con H2 (ver `src/test/resources`).
   - Caso "sin cuerpo" (`@RequestBody(required = false)`), "cuerpo vacío" y propagación de excepciones.
3. **Mapper** — test de **reflexión** (sin BD): `getMethod(...)`, `@Select` contiene `EXEC <sp>` y cada `@param = #{x}`, `@Param` en el orden esperado, `@Results` con columna→propiedad.
4. **Modelo/DTO** — serializa con `ObjectMapper` y comprueba que el JSON usa los nombres originales (`@JsonProperty`); getters/setters/`equals` si el repo exige cobertura de Lombok.
5. **OpenAPI** — `GET /api-docs` con MockMvc: cada `path` tiene respuestas 200/400/401/404/500 y `security`. Protege la anotación compuesta de errores.
6. **Util/config** — `ApplicationTests` (arranque con perfil test), `ErrorResponseAdvice`, `TimeLogger*` ya vienen en la plantilla de repo nuevo.

## Cobertura y Sonar

El pipeline exige cobertura alta en código nuevo (~100 %) y duplicación ≤ 3 %: escribe tests por rama (cada `if` del service) y evita copiar-pegar bloques idénticos entre tests (usa helpers o `@ParameterizedTest`). Confirma con Sonar solo si el usuario lo corre; no declares el quality gate "aprobado".

## Trampas

- Heredocs de bash con Java largo fallan → usa la herramienta Write o scripts Python en el scratchpad. Los fuentes son CRLF.
- `@InjectMocks` por constructor: si el service usa `@Autowired` en campo (maestra) también funciona, pero comprueba que no quede un campo `null` (p. ej. `TimeLogger`).
- `assertEquals` con `LocalDate`/`LocalDateTime`: fija fechas, no uses `now()`.
- Si un test falla por algo que no tocaste, repórtalo aparte ("ya fallaba") con la causa.
