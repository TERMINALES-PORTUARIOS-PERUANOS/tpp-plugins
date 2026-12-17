# Módulo backend nuevo (referencia: lo ya desarrollado)

Para UN solo endpoint de consulta a partir de un SP usa `back-endpoint.md`. Para tests ver `back-tests.md`. Para repo vacío usa `/tpp:back-nuevo` o `/tpp:back-nuevo-copia`.

## 0. Elegir el estilo del repo donde vas a trabajar (no mezclar)

| | **Estilo maestra** (`tpp-ms-neg-mge_maestra`, `pesaje_balanza`) | **Estilo ingreso / commandcenter** |
|---|---|---|
| Ruta | `/maestra/<entidad>/v1/{obtener,listar,grilla,agregar,modificar}` | `/v1/<recurso>[/listado\|/{id}]` |
| Controller | `*Controller`, `@Autowired`, `TimeLogger` (`startAuditLog`/`endAuditLog`) | `*Api` (ingreso) o `*Controller` (commandcenter), `@RequiredArgsConstructor`, `@Slf4j` |
| Service | interfaz `XService` + `service/impl/XServiceImpl` (`@Service("X")`) | clase concreta `XService` |
| Tipos | `model/request/XRequest`, `model/response/XLstResponse`, `XObtResponse`, `XGrdResponse`, `model/Resultado<T>` | `model/X` (fila SP) y `dto/XRequest` |
| Boot | **4.1.1** (Jackson 3 `tools.jackson`, springdoc 3.x) | **3.5.14** (springdoc 2.8.x) |

Antes de escribir, abre en el repo destino un módulo hermano completo (controller + service + mapper + tests) y calca nombres, anotaciones y logging.

## 1. Convención de stored procedures (maestra)

`palTBL_<MOD>_<Entidad><Op>` con `Op` ∈ `Obt` (uno por id), `Lst` (listado con filtros), `Grd` (grilla), `Agr` (alta), `Mod` (modificación). Parámetros `@cpn…` numéricos, `@cpc…` texto, `@cpd…` fecha. Campos de auditoría: `cpcUsuarioCreador` (alta) y `cpcUSuarioActualizador` (modificación; ojo con la **S** mayúscula del SP). Esto describe los SP **existentes** de maestra: se llaman tal cual. Un SP o tabla **nuevos** siguen la skill `tpp:bd-sql` (listado `Lst` dinámico, no `Grd` nuevos; auditoría `cpcUsuarioCambio`/`cpdCambio` y `cpcUsuarioAnula`/`cpdAnula`).

## 2. Pasos

1. **Leer los SP** (los pasa el usuario) y reportar problemas: comas, columnas duplicadas/sin alias, qué devuelve cada SP (`SELECT SCOPE_IDENTITY()` en Agr y `SELECT @id` en Mod → el mapper debe retornar `Integer`, **no `void`**), parámetros nulos (usar `jdbcType=VARCHAR/INTEGER/BIT/BIGINT` en `#{}` cuando puedan ir `null`).
2. **Request/Response**: `@Data @Builder @NoArgsConstructor @AllArgsConstructor` con `@JsonProperty("cpnID_X")` por campo (nombres tal cual el SP). Para Sonar usa nombres camelCase + `@JsonProperty` si el repo aplica la regla de naming (ver skill `tpp:sonar`, `references/back-sonar.md`); en maestra los campos conservan el nombre del SP.
3. **Mapper**: un método por SP; listados `ArrayList<LstResponse>`; `obtener` devuelve un objeto; `agregar/modificar` devuelven `Integer`.
4. **Service**:
   - `agregar`: llama mapper; si el id es `null` lanza excepción; devuelve `Resultado<>("200", "X registrado correctamente", request)` con el id seteado.
   - `modificar`: el SP actualiza todos los campos → **trae el registro actual con `obtener` y completa los campos no enviados** para no pisarlos con `NULL`.
   - Operaciones parciales (p. ej. `actualizar-chofer`): arma un request con el actual + solo lo que cambia.
   - Validaciones de entrada obligatorias → excepción con mensaje claro (`CustomBadRequestException` en estilo ingreso; `RuntimeException` capturada por el `@ExceptionHandler` en maestra).
5. **Controller**: GET para `obtener` (`@RequestParam`) y listados simples; **POST** para `listar` con muchos filtros y para `agregar/modificar`. `ResponseEntity<?>` con `Resultado` en agregar/modificar. Swagger: `@Tag`, `@Operation`, `@ApiResponse` + `@SecurityRequirement(name = "TPP")`; usa la anotación compuesta de errores si el repo la tiene.
6. **Tests** (ver `back-tests.md`): service (merge de `modificar`, id nulo, validaciones), controller (MockMvc o `@InjectMocks`), mapper (anotaciones), modelo.
7. **Revisión de seguridad/permisos**: ¿el endpoint filtra por empresa/sucursal/usuario? Si el front lo consumirá con token, revisa cómo lo hace otro controller del repo; no inventes autorización.
8. **Entrega**: lista de endpoints creados (método + ruta + body), supuestos sobre el SP, resultado de `./gradlew test`. Ejemplos de consumo/Postman solo **al final** y solo si el usuario los pide (skill `tpp:postman`). Sin commit salvo petición.

## Errores frecuentes

- Mapper `void` sobre un SP que devuelve resultset → error de MyBatis/JDBC.
- `modificar` sin merge → campos en `NULL` en BD.
- Prefijo de BD faltante (`Terminal.dbo.`) cuando el SP vive en otra base que la de la conexión.
- Olvidar el `@Param("req")` al usar objeto en `#{req.campo}`.
