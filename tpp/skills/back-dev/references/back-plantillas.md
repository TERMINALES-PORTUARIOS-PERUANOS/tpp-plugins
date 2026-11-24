# Plantillas backend TPP

Reemplaza `Xxx` / `xxx` por el recurso. Paquete `com.tpp.ms`.

## Modelo base + hijo (evita duplicación)

```java
@Data
public abstract class ContenedorViaje {
    @JsonProperty("cpnID_Viaje")
    private Long cpnIdViaje;
    @JsonProperty("IDTicketIngreso")
    private Long idTicketIngreso;   // nombre JSON = columna del SP
    private String cpcContenedor;
}

@Data
@EqualsAndHashCode(callSuper = true)
@ToString(callSuper = true)
public class Xxx extends ContenedorViaje {
    private String cpcOperacion;     // solo columnas propias
}
```

## Mapper con parámetros opcionales y columnas con guion bajo

```java
@Mapper
public interface XxxMapper {

    @Select("<script>" +
            "EXEC Terminal.dbo.palTBL_OPE_XxxLst " +
            "<trim suffixOverrides=','>" +
            "<if test='fechaInicio != null'>@cpdFechaInicio = #{fechaInicio},</if>" +
            "<if test='fechaFin != null'>@cpdFechaFin = #{fechaFin},</if>" +
            "<if test='operacion != null'>@cpcOperacion = #{operacion},</if>" +
            "</trim>" +
            "</script>")
    @Results(id = "xxxResult", value = {
            @Result(column = "cpnID_Viaje", property = "cpnIdViaje"),
            @Result(column = "IDTicketIngreso", property = "idTicketIngreso")
    })
    List<Xxx> listarXxx(@Param("fechaInicio") LocalDate fechaInicio,
                        @Param("fechaFin") LocalDate fechaFin,
                        @Param("operacion") String operacion);
}
```

SP con parámetros obligatorios y sin prefijo de BD:
`@Select("EXEC palTBL_OPE_YyyLst @cpdFechaInicio = #{fechaInicio}, @cpdFechaFin = #{fechaFin}")`

## Service

```java
@Service
@RequiredArgsConstructor
public class XxxService {
    private final XxxMapper xxxMapper;

    public List<Xxx> listarXxx(LocalDate inicio, LocalDate fin, String operacion) {
        if (inicio != null && fin != null && inicio.isAfter(fin)) {
            throw new CustomBadRequestException("La fecha de inicio no puede ser posterior a la fecha fin");
        }
        String op = operacion == null || operacion.isBlank() ? null : operacion.trim().toUpperCase();
        if (op != null && !op.equals("I") && !op.equals("E")) {
            throw new CustomBadRequestException("La operación debe ser I o E");
        }
        return xxxMapper.listarXxx(inicio, fin, op);
    }
}
```

## Anotación compuesta de errores (si el repo no la tiene)

```java
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@Documented
@ApiResponse(responseCode = "401", headers = {@Header(name = "Access-Control-Allow-Origin", schema = @Schema(type = "string"))},
        content = @Content(mediaType = "application/json", schema = @Schema(implementation = ErrorResponseAdvice.class)), description = "Authentication Failure")
@ApiResponse(responseCode = "400", /* idem */ description = "Bad Request")
@ApiResponse(responseCode = "404", /* idem */ description = "Not Found")
@ApiResponse(responseCode = "500", /* idem */ description = "Internal Server Error")
@SecurityRequirement(name = "TPP")
public @interface RespuestasErrorTpp { }
```

## Controller (POST con filtros opcionales)

```java
@Slf4j
@RestController
@RequiredArgsConstructor
@CrossOrigin(origins = "*", maxAge = 3600)
@RequestMapping("/v1/xxx")
@RespuestasErrorTpp
public class XxxController {

    private final XxxService xxxService;

    @Operation(summary = "Listado de Xxx")
    @ApiResponse(responseCode = "200", content = @Content(mediaType = MediaType.APPLICATION_JSON_VALUE,
            array = @ArraySchema(schema = @Schema(implementation = Xxx.class))))
    @PostMapping(path = "/listado", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    ResponseEntity<List<Xxx>> listarXxx(@RequestBody(required = false) XxxRequest body, HttpServletRequest request) {
        XxxRequest filtros = body != null ? body : new XxxRequest();
        log.info("Listando Xxx");
        return ResponseEntity.ok(xxxService.listarXxx(filtros.getFechaInicio(), filtros.getFechaFin(), filtros.getOperacion()));
    }
}
```

## Tests

Service (Mockito):
```java
@ExtendWith(MockitoExtension.class)
class XxxServiceTest {
    @Mock private XxxMapper xxxMapper;
    @InjectMocks private XxxService xxxService;

    @Test
    void testListar_NormalizaOperacion() {
        xxxService.listarXxx(null, null, " i ");
        verify(xxxMapper).listarXxx(null, null, "I");
    }
    @Test
    void testListar_FechaInicioPosteriorFalla() {
        assertThrows(CustomBadRequestException.class,
                () -> xxxService.listarXxx(LocalDate.of(2026, 12, 1), LocalDate.of(2026, 11, 1), null));
        verify(xxxMapper, never()).listarXxx(any(), any(), any());
    }
}
```

Mapper (reflexión, sin BD):
```java
Method m = XxxMapper.class.getMethod("listarXxx", LocalDate.class, LocalDate.class, String.class);
String sql = String.join("", m.getAnnotation(Select.class).value());
assertTrue(sql.contains("EXEC Terminal.dbo.palTBL_OPE_XxxLst"));
assertTrue(sql.contains("@cpdFechaInicio = #{fechaInicio}"));
assertEquals("cpnID_Viaje", m.getAnnotation(Results.class).value()[0].column());
```

Controller: `@InjectMocks` + `@Mock XxxService` + `@Mock HttpServletRequest`; casos: ok, sin cuerpo (`null`), cuerpo vacío, propaga `CustomBadRequestException`.

Modelo: serializa con `ObjectMapper` y verifica que el JSON contiene los nombres originales (`IDTicketIngreso`, `cpnID_Viaje`).

OpenAPI (`@SpringBootTest @AutoConfigureMockMvc @ActiveProfiles("test")`): `GET /api-docs`, recorre `paths` y verifica respuestas 200/400/401/404/500 y `security`.

## Ejemplo de consumo

```bash
curl -X POST "http://localhost:<puerto>/<context-path>/v1/xxx/listado" \
  -H "Content-Type: application/json" -H "Authorization: Bearer <TOKEN>" \
  -d '{"fechaInicio":"2026-11-01","fechaFin":"2026-11-30","operacion":"I"}'
```
