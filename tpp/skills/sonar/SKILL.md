---
name: sonar
description: Estándar de calidad TPP para todo código nuevo o modificado (front Angular o back Java/Spring): Quality Gate de SonarQube sobre New Code (cobertura ≥ 85 %, duplicación ≤ 3 %, ratings A, hotspots revisados), reglas de Sonar que ya fallaron y cómo escribirlas, y cómo verificar antes de entregar. Úsala SIEMPRE que escribas, corrijas o revises código en un repo TPP, al corregir un issue de Sonar o al escribir pruebas.
---

# Calidad TPP (SonarQube) – front y back

Todo código nuevo o modificado debe pasar el **Quality Gate de TPP sobre New Code** sin que nadie tenga que reportar
issues después. Se escribe ya cumpliendo; no "se arregla luego".

| Métrica (New Code) | Condición |
| --- | --- |
| Security Hotspots Reviewed | 100 %: no introducir hotspots (o justificarlos con `// NOSONAR` + validación real) |
| Coverage | ≥ 85 % (front: `coverage/lcov.info` de `npm test`; back: JaCoCo XML) |
| Duplicated Lines | ≤ 3 %: un componente/servicio genérico + tabla de datos, nunca copiar por pantalla |
| Maintainability / Reliability / Security Rating | A: cero issues Medium/High; evitar también los Low |

Sonar analiza también las **specs/tests**: ahí aplican las mismas reglas.

## Cobertura del New Code

- Toda línea que se toca (aunque sea para corregir un issue) pasa a ser código nuevo y debe quedar cubierta **con sus
  ramas** (`??`, `?:`, `&&`, `catch`, parámetros por defecto, `if` sin `else`).
- Código que usa `window`/`globalThis` (navegar, abrir pestañas, iframes, `history`) se escribe recibiendo la ventana
  como parámetro (`fn(ventana: VentanaX = globalThis)`) para probarlo con dobles.
- Lógica en funciones puras exportadas (`core/*.ts`) en vez de dentro de componentes sin pruebas: así se prueban sin
  montar la pantalla (ej.: `inicialesDe`, `nombreCorto`, `pantallaDe`).
- Antes de entregar, revisar en `coverage/lcov.info` los archivos modificados: no deben quedar `DA:n,0` ni
  `BRDA:...,0` en líneas nuevas.
  ```bash
  awk '/SF:.*(archivo1|archivo2)\.ts/{f=1;print} f&&/end_of_record/{f=0} f&&(/DA:[0-9]+,0$/||/BRDA:.*,0$/)' coverage/lcov.info
  ```
- Back: JaCoCo excluye `model`, `mapper`, `util`, `dto`, `repository`, `exception` (ver `jacocoTestReport` del repo).
  Controladores y `service/impl` deben quedar cubiertos. Revisar el XML (`build/reports/jacoco/test/jacocoTestReport.xml`)
  buscando el método nuevo con `missed="0"`.

## Front (TypeScript / Angular) – reglas que ya fallaron

- **S2068 hard-coded password**: nunca `x.type = 'password'` ni literales `'password'` asignados a variables o
  propiedades con "password" en el nombre. Usar una constante neutra (`const INPUT_OCULTO = 'password'`) y un helper.
- **S6268 bypassSecurityTrust\***: un solo servicio que arma la URL, valida que `new URL(url).origin` sea el del
  environment y solo entonces llama `bypassSecurityTrustResourceUrl(url); // NOSONAR` en un método privado.
  Referencia: `tpp-web-core-mytpp/src/app/pages/mytpp/mytpp-url.service.ts`.
- **S2245 PRNG**: no `Math.random()`; usar `crypto.randomUUID()` / `crypto.getRandomValues()`.
- **S7764**: `globalThis` en vez de `window` (`globalThis.location`, `globalThis.open`; en specs
  `vi.spyOn(globalThis, 'open')`).
- **S7781**: `replaceAll(...)` en vez de `replace(/.../g, ...)`.
- **S5850 regex con anclas y `|`**: agrupar, `/(?:^-)|(?:-$)/g`, no `/^-|-$/g`.
- **S2871 / S4043 sort**: no `arr.sort()` sin comparador ni sort dentro de una expresión:
  `[...arr].sort((a, b) => a.localeCompare(b))` en sentencia aparte, o `reduce` si solo se busca el máximo/mínimo.
- **S4325 aserciones innecesarias**: con `strictNullChecks: false` no usar `!` ni casts que no cambian el tipo.
- **S7059 async en constructor** (Reliability High): nunca `subscribe`/`then`/`await`/`void this.cargar()` en el
  constructor. La carga va en `ngOnInit()` (`implements OnInit`); el constructor solo inyecta e inicializa campos.
- **S6544 Promise en un condicional** (Reliability Medium): nunca `if (promesa)`, `promesa ? a : b`, `!promesa` ni
  `promesa && …` con algo que es o puede ser `Promise` (p. ej. el valor de un `Map<..., Promise<T>>` usado como caché).
  Comparar explícitamente: `if (guardado !== undefined) return guardado;` o `this.pedidos.has(id)`. Tampoco pasar una
  función `async` donde se espera un callback `void` (`forEach(async …)`, `addEventListener('x', async …)`).
- **S1994 `for` con contador ajeno**: la condición del `for` debe usar la variable que incrementa; si no, `while`.
- **S3516 retorno invariable** (Maintainability **Blocker**): una función con varios `return` no puede devolver siempre
  lo mismo. Si el resultado no aporta, la función es `void`.
- Imports o componentes sin uso en `imports: [...]` (warning NG8113): quitarlos.
- Tipos `any` nuevos: evitarlos; tipar con interfaces de `interfaces/api.interfaces.ts`.

## Back (Java / Spring Boot) – reglas

- Sin credenciales, tokens ni URLs con usuario/clave en código, `application.yaml` ni `sonar-project.properties`:
  variables de entorno o parámetros de SSM (la canalización ya los lee).
- `SecureRandom` en vez de `Random` para ids/tokens; nada de `printStackTrace()` ni `System.out` (logger `@Slf4j`).
- **S3516** también aplica en Java.
- Nombres de parámetros/variables nuevos en camelCase (`cpnIdSolucionTipo`), aunque el repo ignore S116/S117:
  los `@PathVariable("cpnID_SolucionTipo")` y `@Param("cpnID_Solucion")` conservan el nombre que espera la API o el SP.
- Sin duplicación: si dos `@Select` devuelven las mismas columnas, nombrar el mapeo (`@Results(id = "x", value = …)`)
  y reutilizarlo con `@ResultMap("x")`.

## Pruebas: patrones que funcionan

- Front (Vitest 4 + jsdom + `@angular/build:unit-test`): `TestBed` con `provideZonelessChangeDetection()`,
  `provideHttpClient()`, `provideHttpClientTesting()` y `HttpTestingController.expectOne({ method, url })`.
  Servicios simulados con `{ provide: X, useValue: { metodo: vi.fn() } }`. Para la consola:
  `vi.spyOn(globalThis.console, 'info').mockImplementation(() => undefined)` y `mockRestore()` al final.
- El script `npm test` de los fronts TPP es `node scripts/pruebas.mjs`: corre `ng test --watch=false --coverage`
  (ignora las opciones de Karma que manda la canalización) y copia el lcov a `coverage/lcov.info` para Sonar.
- Si la ruta del proyecto tiene paréntesis o caracteres de glob (p. ej. `Downloads\app (1)`), Vitest dice
  "No test files found": correrlo desde una unidad sin paréntesis (`subst X: "ruta"` y luego `subst X: /D`).
- Back (JUnit 5 + Mockito): controlador con `@ExtendWith(MockitoExtension.class)`, `@Mock` del servicio y de
  `TimeLogger`, verificar `startAuditLog`/`endAuditLog`. Service impl con `@Mock` del mapper.
- Si la prueba de contexto de Spring está `@Disabled`, agregar una prueba sin BD que registre el mapper:
  ```java
  Configuration configuration = new Configuration();
  configuration.addMapper(SolucionMapper.class); // falla si @ResultMap/@Results están mal
  ```

## Ahorro de tokens al escribir código y pruebas

- Antes de escribir algo de cero, buscar si ya existe en el repo o en las plantillas del plugin tpp (`skills/*/plantillas`) (sesión de MyTPP, menú,
  nombre, logs, URL de iframe, tema PrimeNG, script de pruebas, SQL, prueba de mapper) y copiarlo.
- Leer solo lo necesario: `grep`/`Glob` para ubicar, `Read` con `offset/limit`; no releer archivos ya leídos.
- Correr primero solo las pruebas del archivo tocado y al final la suite completa con cobertura.
- Ediciones mecánicas repetidas (muchas rutas, imports): un script (Python/sed) en vez de editar archivo por archivo.
- Revisar cobertura con el `awk` sobre `lcov.info` en vez de leer el reporte HTML.
- Umbral por archivo: si `vitest-base.config.ts` tiene `thresholds.perFile` (90 % de líneas), cada archivo tocado debe
  llegar a ese porcentaje, no solo el total.

## Verificación antes de decir "listo"

1. Front: `npm test` → revisar **exit code** y que no haya líneas `ERROR: Coverage`; luego el `awk` de arriba sobre
   los archivos tocados. `npx ng build` sin errores.
2. Back: `./gradlew test jacocoTestReport` (en Windows, si falla con "Unable to establish loopback connection":
   `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/tmp/udsock`).
3. `grep` sobre lo modificado buscando los patrones prohibidos (`window.`, `Math.random`, `.sort()`, `replace(/`,
   `bypassSecurity`, `constructor() { … subscribe`, `if (` sobre promesas, `System.out`, `printStackTrace`).
4. Informar el resultado real: número de pruebas, exit code y si quedó algo sin cubrir. Nunca decir "pasa" sin haberlo
   corrido.


> Rutas `skills/...`: relativas a la raíz del plugin `tpp`. Desde la carpeta de esta skill, sube dos niveles (`../../skills/...`).

## Backend: modelos y duplicación

Detalle de los issues típicos en modelos Java (S1104, naming, S1192, S107) y cómo bajar duplicación: [references/back-sonar.md](references/back-sonar.md).
