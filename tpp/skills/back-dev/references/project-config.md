# Configuración base de proyectos (TPP · Java / Spring Boot)

Este archivo es la **única fuente de verdad** para generar y mantener proyectos Java + Spring Boot con GitHub Copilot en VS Code. El prompt [`/nuevo-proyecto`](../.github/prompts/nuevo-proyecto.prompt.md) y todas las reglas en [`.github/instructions/`](../.github/instructions/) leen los valores de aquí.

Si cambias algo en este archivo (por ejemplo, subes la versión de Spring Boot o agregas un motor de BD nuevo), el próximo proyecto generado con `/nuevo-proyecto` usará el valor nuevo automáticamente, y Copilot debería seguir usando estas reglas al generar clases nuevas en proyectos existentes que incluyan este archivo.

> Basado en el relevamiento de los proyectos de ejemplo en `C:\Alexis\Proyectos AWS` (BTS-FASE2, GATE-IN, GATE-OUT, TMS). Donde esos proyectos eran inconsistentes entre sí, aquí se fija **una sola convención** para que todo lo nuevo sea uniforme.

---

## 1. Versiones base (por defecto)

| Ítem | Valor por defecto | Notas |
|---|---|---|
| Java | **21** | vía `java.toolchain.languageVersion` en Gradle |
| Spring Boot | **3.5.x** | última minor estable de la línea 3.5 |
| Gradle | Groovy DSL (`build.gradle`, no `.kts`) | consistente con todos los proyectos de ejemplo |
| Spring Dependency Management plugin | última compatible con Boot 3.5 | `io.spring.dependency-management` |
| Spring Cloud BOM | última compatible con Boot 3.5 (verificar tabla de compatibilidad de Spring Cloud) | solo si el proyecto necesita `spring-cloud-*` |

Estos valores son el **default sugerido**. El prompt `/nuevo-proyecto` siempre debe mostrarlos y preguntar si se confirman o se cambian para ese proyecto puntual (por ejemplo, un microservicio que deba integrar con un sistema legado en Java 17).

---

## 2. Convención de nombre de proyecto

Patrón obligatorio (kebab-case, todo minúsculas):

```
tpp-<tipo>-<dominio>[-<submodulo>]
```

- `tpp-` — prefijo fijo de la organización.
- `<tipo>` — uno de:
  - `ms-neg` — microservicio de negocio (nuevo, arquitectura moderna). **Tipo por defecto para proyectos nuevos.**
  - `core-app` — aplicación core / backend de un módulo funcional existente.
  - `int-app` — servicio de integración con sistemas externos/terceros.
  - `web` — frontend (Angular). Fuera del alcance de esta plantilla Java.
- `<dominio>` — nombre corto del dominio de negocio, en minúsculas, palabras separadas por `_` (ej. `doc_direccionamiento`, `vacios_gatein`, `trans_reportes`).
- `<submodulo>` — opcional, cuando el dominio tiene una variante específica.

Regex de validación:

```
^tpp-(ms-neg|core-app|int-app)-[a-z0-9]+(_[a-z0-9]+)*$
```

Ejemplos válidos: `tpp-ms-neg-doc_direccionamiento`, `tpp-core-app-vacios_citas`, `tpp-int-app-tms_calle`.
Ejemplos inválidos: `TPP-MS-Facturacion` (mayúsculas), `tpp_ms_neg_pagos` (guiones bajos en vez de guiones entre segmentos), `ms-neg-pagos` (sin prefijo `tpp-`).

---

## 3. Paquete raíz Java

Convención fija (dominio invertido con prefijo país):

```
pe.com.tpp.<dominio>[.<submodulo>]
```

- `<dominio>` y `<submodulo>` derivan del nombre del proyecto (sin guiones bajos, cada segmento separado por `_` pasa a ser un sub-paquete o se colapsa según legibilidad — a criterio de quien genera, pero siempre en minúsculas y sin abreviar de forma ambigua).
- Ejemplo: `tpp-ms-neg-doc_direccionamiento` → `pe.com.tpp.doc.direccionamiento`.
- Ejemplo: `tpp-core-app-vacios_gatein` → `pe.com.tpp.vacios.gatein`.

No usar `com.tpp.*` (sin el prefijo `pe`) en proyectos nuevos, aunque existan ejemplos legados así.

---

## 4. Acceso a datos (configurable)

| Opción | Cuándo usarla |
|---|---|
| **`jpa`** (Spring Data JPA + Hibernate) — **default** | Proyectos nuevos sin dependencia de stored procedures legados. Repositorios `XxxRepository extends JpaRepository<Entity, ID>`. |
| **`mybatis`** | Cuando el proyecto debe reutilizar stored procedures / SQL existentes de un sistema legado (muy común en BTS-FASE2/GATE-IN). Mappers `XxxMapper` con `@Mapper` + `@Select`/`@Insert`/`@Update`. |
| **`jpa+mybatis`** | Casos híbridos (ej. lectura vía JPA, reportes complejos vía stored procedure MyBatis). Evitar salvo necesidad real — complica el mantenimiento. |

El prompt `/nuevo-proyecto` debe preguntar cuál usar si no es evidente por el contexto (por ejemplo, si el usuario menciona que va a consumir procedimientos almacenados existentes, sugerir `mybatis`).

**MapStruct NO se agrega por defecto.** Solo agregarlo si el proyecto realmente lo va a usar (evitar el anti-patrón detectado de dependencias declaradas y nunca usadas).

---

## 5. Motor de base de datos (configurable)

| Motor | Driver Gradle | `driver-class-name` |
|---|---|---|
| **SQL Server** — default | `com.microsoft.sqlserver:mssql-jdbc` | `com.microsoft.sqlserver.jdbc.SQLServerDriver` |
| PostgreSQL | `org.postgresql:postgresql` | `org.postgresql.Driver` |
| MySQL | `com.mysql:mysql-connector-j` | `com.mysql.cj.jdbc.Driver` |
| Oracle | `com.oracle.database.jdbc:ojdbc11` | `oracle.jdbc.OracleDriver` |

Si el proyecto necesita **dos datasources** (patrón visto en `tpp-ms-neg-doc_direccionamiento`), usar dos `@Configuration` separadas (`PrimaryDataSourceConfig`, `SecondaryDataSourceConfig`) con `@Primary` en la principal, y prefijos `spring.datasource.primary.*` / `spring.datasource.secondary.*` en el YAML — nunca `spring.datasource.sqlserver.*` (evitar acoplar el nombre de la propiedad al motor de BD).

**Regla de seguridad no negociable:** ninguna credencial (usuario, password, access key) se escribe literal en `application.yaml`, `build.gradle` ni en ningún archivo versionado. Siempre `${VARIABLE_DE_ENTORNO}` con placeholder, documentado en `docs/variables-entorno.md` del proyecto generado (el prompt debe crear ese archivo).

---

## 6. Wrapper de respuesta HTTP (estandarizado — sin excepciones)

Los proyectos de ejemplo usan 3 formatos distintos de respuesta exitosa (`CustomHttpResponse`, `CustomResponse`, o `ResponseEntity` directo). **Para toda plantilla nueva se usa un único formato**:

```java
public class ApiResponse<T> {
    private String code;       // "OK", "CREATED", código de negocio, etc.
    private String message;
    private T data;
    private Instant timestamp;
    private String path;       // request URI, para trazabilidad
}
```

- Todo `@RestController` retorna `ResponseEntity<ApiResponse<T>>`.
- El manejador global de excepciones también retorna `ApiResponse<Void>` (no una clase de error distinta) para que el contrato de respuesta sea uno solo — reemplaza al viejo `ErrorResponseAdvice` (se mantiene el mismo conjunto de `@ExceptionHandler` que ya era consistente en los ejemplos, solo cambia la forma del cuerpo de respuesta).

---

## 7. Manejo de excepciones (mantener el patrón existente — es el más consistente del ecosistema)

Mantener, en `util/exception` (o `exception/` si se prefiere ese nombre — decidir una vez y ser consistente en toda la plantilla):

- `GlobalExceptionHandler` (`@RestControllerAdvice`) — nombre nuevo, reemplaza a `ExceptionControllerAdvice` solo por claridad; mismo comportamiento.
- `CustomBadRequestException`, `CustomUnprocessableEntityException`, y excepciones de dominio específicas (`<Dominio>Exception`) que extiendan de una `BusinessException` base.
- Manejo explícito de: `MethodArgumentNotValidException`, `ConstraintViolationException`, `HttpMessageNotReadableException`, `MaxUploadSizeExceededException`, más un handler genérico de `Exception`.
- Zona horaria de los timestamps: `America/Lima`, vía `ZoneId.of("America/Lima")` (no hardcodear el offset).

---

## 8. Auditoría de requests (opcional, activar por proyecto)

Los ejemplos incluyen un componente `TimeRecord` + `TimeLoggerAgent` (correlación por `MDC`/UUID, log de entrada/salida por request) casi idéntico en todos. Es útil pero añade acoplamiento. **Por defecto: activado**, salvo que el usuario indique lo contrario al generar el proyecto. Si se activa, se genera en `util/audit/`.

---

## 9. Estructura de paquetes fija

```
pe.com.tpp.<dominio>[.<submodulo>]
├── Application.java                    (clase @SpringBootApplication, nombre: <Dominio>Application)
├── config/                             (@Configuration: datasource(s), CORS, OpenAPI, AWS, etc.)
├── controller/                         (@RestController, sufijo obligatorio "Controller")
├── service/
│   ├── <Dominio>Service.java           (interfaz)
│   └── impl/<Dominio>ServiceImpl.java  (implementación, siempre con interfaz — no clases concretas sueltas)
├── repository/  (si jpa)  o  mapper/  (si mybatis)
├── model/
│   ├── entity/                         (entidades JPA @Entity, o POJOs de fila si es MyBatis)
│   ├── request/                        (DTOs de entrada, sufijo "Request")
│   └── response/                       (DTOs de salida, sufijo "Response")
├── util/
│   ├── Constants.java                  (una sola clase de constantes, en inglés — eliminar duplicado "Constantes")
│   ├── ApiResponse.java
│   ├── exception/                      (ver sección 7)
│   └── audit/                          (ver sección 8, si está activo)
```

Sufijos de clase obligatorios:

| Capa | Sufijo |
|---|---|
| Controller | `Controller` (nunca `API` ni sin sufijo) |
| Service (interfaz) | `Service` |
| Service (impl) | `ServiceImpl`, en subpaquete `impl` |
| Repository JPA | `Repository` |
| Mapper MyBatis | `Mapper` |
| Entidad | sin sufijo, nombre de dominio (`Nave`, `Empresa`) |
| Request | `Request` |
| Response | `Response` |
| Excepción de dominio | `Exception` |

---

## 10. Infraestructura del proyecto generado

- **Dockerfile**: `amazoncorretto:21` (o la imagen que corresponda a la versión de Java elegida), copia `app.jar`, `ENTRYPOINT` con `-Duser.timezone=America/Lima`. Sin memoria fija hardcodeada salvo que se indique (los `-Xms128m -Xmx128m` de los ejemplos son muy bajos para microservicios modernos — usar `-XX:MaxRAMPercentage` en su lugar y dejarlo configurable).
- **`application.yaml`**: único archivo, sin variantes por perfil (la diferenciación de ambiente se resuelve fuera del código, vía variables de entorno / pipeline), consistente con el patrón observado.
- **`.gitignore`**: estándar Gradle/Spring/IDE (igual al de los ejemplos, ya es correcto).
- **Sin credenciales ni tokens en ningún archivo versionado** — incluidos `build.gradle` (bloque `flyway{}` si se usa) y `sonar-project.properties`.
- **README.md** del proyecto generado: debe documentar cómo levantar el proyecto localmente y qué variables de entorno espera.

---

## 11. Estándar de nomenclatura de base de datos (obligatorio)

Toda tabla, columna, clave, consulta SQL y stored procedure de estos proyectos sigue el **Estándar de Base de Datos TPP con las revisiones del DBA (25/11 y 01/12/2026)**. La fuente es la skill `tpp:bd-sql` (`SKILL.md` y `references/estandar-bd-tpp.md`); si algo aquí difiere, prevalece esa skill. En resumen: tablas `TBL_<AREA>_<Nombre>`, campos `cp<n|c|d><Nombre>`, PK `cpnID_<Tabla>`, **tipos nativos** (no `TDDU_*`), los 7 campos de auditoría (`cpnID_EstadoRegistro`, `cpcUsuarioCreador`, `cpdCreacion`, `cpcUsuarioCambio`, `cpdCambio`, `cpcUsuarioAnula`, `cpdAnula`) y restricciones con prefijo `PK_`/`FK_`/`AK_`/`IE_`/`IF_`/`DF_`. SP `Obt`/`Lst`/`Agr`/`Mod` con `CREATE PROCEDURE`, `Lst` dinámico con `sp_executesql`, sin `GRANT` ni `OPTION (RECOMPILE)`.

Esto reemplaza/complementa la sección 9: cuando generes una entidad (`model/entity/`), además de los sufijos de clase de esa sección, la entidad debe extender `AuditableEntity` y mapear sus columnas con el estándar `cpx`.

## 12. Cómo modificar estas reglas

1. Edita este archivo (`docs/project-config.md`).
2. Si el cambio afecta el código generado por capa (por ejemplo, cambiar el wrapper de respuesta), actualiza también el archivo correspondiente en `.github/instructions/`.
3. Si el cambio afecta el flujo de creación de un proyecto nuevo (por ejemplo, agregar una pregunta más), actualiza `.github/prompts/nuevo-proyecto.prompt.md`.
4. No hace falta reiniciar VS Code — Copilot relee estos archivos en cada solicitud.
