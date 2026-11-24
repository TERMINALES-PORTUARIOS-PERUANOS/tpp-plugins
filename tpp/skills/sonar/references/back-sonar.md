# Sonar en los backends TPP

Quality gate observado: cobertura en nuevo código alta (~100 %), **duplicación ≤ 3 %**, mantenibilidad A.

## Issues típicos en modelos (61 issues de un golpe)

| Regla | Causa | Arreglo |
|---|---|---|
| S1104 | campos `public` | `private` + `@Data` de Lombok |
| naming `^[a-z][a-zA-Z0-9]*$` | campos tipo `cpnID_Viaje` | camelCase (`cpnIdViaje`) + `@JsonProperty("cpnID_Viaje")` para el JSON + `@Result` en el mapper para la columna |
| S1192 | literal repetido | constante `private static final String` |
| S107 | demasiados parámetros | agrupar en un DTO |

Si renombras el campo, **siempre** conserva el JSON con `@JsonProperty` y mapea la columna con `@Results/@Result`; si no, la columna llega `null` o el front deja de leer el campo.

## Duplicación

- Dos listados con las mismas 40 columnas → clase base abstracta `@Data` + hijos con `@EqualsAndHashCode(callSuper = true)`.
- Bloque de `@ApiResponse` 401/400/404/500 repetido en cada controller → anotación compuesta `@RespuestasErrorTpp` (meta-anotación con `@Target(TYPE)`, `@Retention(RUNTIME)`). Springdoc la resuelve; compruébalo con `OpenApiDocsTest`.
- Tests con arreglos idénticos → métodos auxiliares o `@ParameterizedTest`.
- Sonar mide duplicación también en tests y en SQL de `@Select` largos: si dos mapper repiten un SELECT, extrae la constante.

## Verificación local

```bash
./gradlew test            # y mira build/reports/jacoco si el repo lo genera
```
Sonar solo confirma tras volver a correr el pipeline: dilo al usuario, no lo des por bueno.
