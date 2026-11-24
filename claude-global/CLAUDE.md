# Preferencias globales TPP

## Idioma

- Responde siempre en español, incluyendo explicaciones, resúmenes, preguntas y mensajes de cierre.
- Explica todo en español aunque el código, los comandos, los errores o la documentación de origen estén en otro idioma.
- Mantén en su idioma original solo lo que no deba traducirse: código, nombres de archivos, comandos, identificadores y citas textuales.

## Estándar de calidad TPP (SonarQube) – aplica a todo repo, front o back

Todo código nuevo o modificado (repos nuevos, clases nuevas, cambios) debe pasar el **Quality Gate de TPP sobre New Code**
sin que el usuario tenga que reportar issues después. Escribir el código ya cumpliendo; no "arreglar luego".

| Métrica (New Code) | Condición para pasar |
| --- | --- |
| Security Hotspots Reviewed | 100 % → no introducir hotspots (o justificarlos con `// NOSONAR` + validación real) |
| Coverage | ≥ 85 % (front: lcov de `npm test`; back: JaCoCo) |
| Duplicated Lines | ≤ 3 % → nada de copiar componentes/servicios por pantalla: un componente/servicio genérico + tabla de rutas |
| Maintainability / Reliability / Security Rating | A → cero issues de severidad Medium o High; evitar también los Low |

Sonar analiza también las **specs/tests**: aplican las mismas reglas ahí.

**Cobertura de New Code:** toda línea que se toca (incluso al corregir un issue) pasa a ser código nuevo y debe quedar
cubierta con sus ramas (`??`, `?:`, `catch`). Código que usa `window`/`globalThis` (navegar, iframes) se escribe con la
ventana como parámetro (`fn(ventana = globalThis)`) para probarlo con dobles. Revisar `coverage/lcov.info`
(`DA:n,0` y `BRDA:...,0`) de los archivos modificados antes de entregar.

### SCA – OWASP Dependency-Check en la canalización (fronts y backs)

La canalización reprueba con **cualquier CVE CRITICAL o HIGH** en dependencias (usa `npm ci`, o sea el `package-lock.json`).
Al crear o copiar un repo, partir de las `overrides` vigentes del repo de referencia más actualizado (hoy
`generalTPP/tpp-web-core`) y, si aparece un CVE, fijar la versión corregida en `overrides` (npm) o en el BOM/
`dependencyManagement` (Gradle/Maven) y regenerar el lock. Ejemplo ya visto: `"webpack-dev-server": "5.2.7"`
(CVE-2026-112085). Verificar con `npm ls <paquete>` que quede la versión corregida.

### Trivy sobre la imagen (backs Java): `trivy image --severity CRITICAL,HIGH --ignore-unfixed`

Escanea las librerías dentro de `app.jar`. Al crear un repo o tocar `build.gradle`, partir de las versiones parchadas
vigentes (no de las que trae el BOM de Spring Boot) y fijarlas **en un solo lugar**:
- `ext { set('tomcat.version', ...); set('jackson-bom.version', ...); set('netty.version', ...); ... }` y, si hay
  `resolutionStrategy.eachDependency`, que lea `project.ext['tomcat.version']` en vez de repetir el literal (si quedan
  dos literales, uno se olvida y Trivy sigue fallando).
- Jackson: forzar también `com.fasterxml.jackson.core:*` (salvo `jackson-annotations`) con la versión del BOM, porque
  otras librerías (springdoc, AWS SDK) traen 2.17/2.21.
- Elegir la **mayor** "Fixed Version" de la misma línea (p. ej. Tomcat 10.1.x → la más alta de todos los CVE).
- Versiones mínimas ya exigidas (nov-2026): Tomcat **10.1.59**, Jackson **2.18.11**, Netty 4.1.136.Final,
  Spring Framework 6.2.19, Micrometer 1.15.12.
- Verificar antes de entregar: `./gradlew dependencies --configuration runtimeClasspath | grep -E "tomcat|jackson"`
  y `unzip -l build/libs/app.jar | grep -E "tomcat-embed-core|jackson-(core|databind)-"`.
- Si Gradle falla localmente con "Unable to establish loopback connection": `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/tmp/udsock`.

### Front (TypeScript / Angular) – reglas que ya fallaron y cómo escribirlas

- **S2068 hard-coded password**: nunca `x.type = 'password'` ni literales `'password'` asignados a variables/propiedades
  con "password" en el nombre. Usar constante neutra: `const INPUT_OCULTO = 'password'` y un helper.
- **S6268 bypassSecurityTrust\***: un solo servicio que arma la URL, valida que `new URL(url).origin` sea el del
  environment y solo entonces llama `bypassSecurityTrustResourceUrl(url); // NOSONAR` en un método privado.
  Patrón de referencia: `generalTPP/tpp-web-core/src/app/pages/rpa/rpa-url.service.ts`.
- **S2245 PRNG**: no `Math.random()` → `crypto.randomUUID()` / `crypto.getRandomValues()`.
- **S7764**: `globalThis` en vez de `window` (`globalThis.location`, `globalThis.open`, `globalThis.top`, specs: `vi.spyOn(globalThis, 'open')`).
- **S7781**: `replaceAll(...)` en vez de `replace(/.../g, ...)`.
- **S5850 regex con anclas y `|`**: agrupar → `/(?:^-)|(?:-$)/g`, no `/^-|-$/g`.
- **S2871 / S4043 sort**: no `arr.sort()` sin comparador ni sort dentro de una expresión; usar
  `[...arr].sort((a, b) => a.localeCompare(b))` en sentencia aparte, o `reduce` si solo se busca el máximo/mínimo.
- **S4325 aserciones innecesarias**: si el tsconfig tiene `strictNullChecks: false`, no usar `!` (non-null) ni casts
  que no cambian el tipo.
- **S7059 async en constructor** (Reliability High): nunca `constructor() { void this.cargar(); }` ni
  `subscribe`/`then`/`await` en el constructor. La carga inicial va en `ngOnInit()` (`implements OnInit`); el
  constructor solo inyecta e inicializa campos.
- **S1994 `for` con contador ajeno**: la condición del `for` debe usar la variable que incrementa. No
  `for (let n = 2; this.existe(id); n++) { id = ... }` → usar `while (this.existe(id)) { n++; id = ...; }`.
- **S3516 retorno invariable** (Maintainability **Blocker**): una función con varios `return` no puede devolver siempre
  lo mismo (p. ej. `if (existe) { return id; } ...; return id;`). Si el resultado no aporta, la función es `void`
  (early `return;`); si se necesita el valor, que realmente varíe (o un solo `return` al final). Aplica también en Java.
- **S6544 Promise en un condicional** (Reliability Medium): nunca `if (promesa)`, `promesa ? a : b`, `!promesa` ni
  `promesa && ...` con algo que es o puede ser `Promise` (p. ej. el valor de un `Map<..., Promise<T>>` que se usa como
  caché: `const guardado = this.pedidos.get(id); if (guardado) ...`). Una Promise siempre es "truthy". Comparar
  explícitamente: `if (guardado !== undefined) { return guardado; }`, o usar `this.pedidos.has(id)`. Tampoco pasar una
  función `async` donde se espera un callback `void` (`forEach(async ...)`, `addEventListener('x', async ...)`).
- Imports/componentes sin uso en `imports: [...]` (warning NG8113) → quitarlos.
- Verificar `npm test`: revisar **exit code** y líneas `ERROR: Coverage`, no solo el total de pruebas.

### Back (Java / Spring Boot)

- Sin credenciales, tokens ni URLs con usuario/clave en código o `application.yaml`: variables de entorno.
- `SecureRandom` en vez de `Random` para ids/tokens; no `printStackTrace()` ni `System.out` (usar logger).
- Cobertura JaCoCo ≥ 85 % del código nuevo; DTOs/config excluidos solo si el repo ya los excluye.
- Sin duplicación: lógica común en servicios/utilidades compartidas.

Antes de dar por terminado un cambio: correr pruebas con cobertura y revisar estos patrones con grep en lo modificado.

### Aplicaciones que se abren desde MyTPP (menús en Seguridad TPP / BD_GEVERANDES)

Directiva para toda aplicación nueva o existente que arma su menú con `tpp-app-core inicio/listarmenu`:
- **La ruta del menú grabada en BD (`cpcControlador`/`router`) es la misma ruta del router de Angular**, sin barra
  inicial. Todas las pantallas cuelgan de un prefijo propio de la aplicación (p. ej. Contratos: `contrato/bandeja`,
  `contrato/contratos`, `contrato/contratos/nuevo`). La aplicación reconoce cada menú **solo por la ruta**, nunca por el
  nombre; si no coincide, no se muestra.
- **Al crear o cambiar pantallas, decirle siempre al usuario la tabla de rutas a registrar en BD** (Menú padre, Menú
  hijo, Ruta), sacada de la tabla de pantallas/`Routes` de la aplicación, para que lo grabado coincida.
- Niveles: el menú padre se graba con `cpnNivelMenu = 1` y los hijos con `2`. `listarmenu` solo arma como padres los de
  nivel 1: con nivel 0 devuelve `[]` y la aplicación dice "No tiene menús". `menu/v1/listar` no devuelve
  `cpnNivelMenu`, así que al modificar un menú hay que enviarlo explícitamente (nunca reenviar el del listado).
- La aplicación recibe su `cpnID_Solucion` en la dirección (lo envía MyTPP al "Abrir") y con él pide sus menús; no
  dejarlo fijo en el código.
- **Perfiles (roles) desde Seguridad TPP**: la aplicación no administra roles. Al crear o migrar una aplicación, leer
  sus roles/permisos y **entregar la tabla de perfiles a crear** (`GRP_TPP_<APP>_<ROL>` y `GRP_TPP_<APP>_ADMINISTRADOR`,
  con roles, qué puede hacer y menús). Los grupos de la BD de seguridad no pasan a Cognito: el back los consulta a
  `tpp_credenciales` `GET /v1/acceso/user-config` con el usuario del idToken validado y el mismo idToken (nunca de
  `cpcPerfiles` de la dirección), los traduce en una clase utilitaria única, deja al usuario con exactamente esos roles en cada ingreso y
  **valida cada acción** (403 con "Solicite a Seguridad TI el perfil …"); el front solo muestra lo que el back permite
  (`core/perfiles.ts`). Detalle: skill `tpp:integracion-mytpp`.
- **Scripts de seguridad**: al crear o migrar una aplicación, entregar dos scripts SQL para BD_GEVERANDES desde las
  plantillas de `skills/bd-sql/plantillas/sql` (1: solución si falta + menús padre y en seguida sus hijos con
  Interface/Formulario/MenuFormulario/SolucionMenuFormulario; 2: perfiles `GRP_TPP_<APP>_*`, solo
  `TBL_SEG_Miembro` + `TBL_SEG_Grupo`; los menús de cada perfil se asignan en el módulo de seguridad), con
  `@cpnSimular = 1` por defecto, idempotentes y probados en LocalDB. Los ejecuta el DBA, nunca la IA. Detalle: skill
  `tpp:bd-sql`.

### Fronts de aplicaciones de MyTPP (estructura y estilo)

- **Sin perfil ni configuración propios**: nada de "Mi perfil", "Mi perfil y seguridad", cambio de clave/MFA,
  configuración de perfil, de roles ni de menús dentro de la aplicación. Eso lo gestiona MyTPP / Seguridad TPP.
  El menú del usuario solo tiene opciones de la aplicación y "Volver a MyTPP".
- **Nombre del usuario**: viene de MyTPP en `cpcPersonaEmpresa` ("APELLIDO_PATERNO APELLIDO_MATERNO NOMBRES", el que
  muestra la cabecera del portal); MyTPP lo pasa al iframe y TPP Identity lo reenvía al "Abrir". No usar
  `name`/`family_name` de Cognito (vienen como "-"). Mostrar "Hola, <primer nombre>", el nombre corto
  "<Nombre> <Apellido paterno>" y en el círculo las iniciales de nombre y apellido (CZ). Referencia:
  Contratos `core/persona.ts` (`nombreCorto`, `inicialesDe`). Al refrescar el usuario con el back (`auth/me`),
  conservar el nombre recibido de MyTPP; el back guarda el mismo nombre corto desde `cpcPersonaEmpresa` de
  `tpp_credenciales user-config` (`PersonaTpp`), nunca el "-" de Cognito.
- **Mensajes o avisos cuyo propósito no esté claro, no se muestran** hasta definirlos con el usuario.
- **Paleta TPP obligatoria** (la de MyTPP y `tpp-web-aplicaciones/src/app/core/tema-tpp.ts`), sin paletas propias:
  primario naranja `#FF6C37` (50 `#FFF1EB` … 600 `#CC562C` … 900 `#33160B`); neutros `#F7F7F8`, `#EFF0F1`, `#DEE0E2`,
  `#BDC2C6`, `#9DA3A9`, `#7C858D`, `#5B6670`, `#49525A`, `#373D43`, `#24292D`, `#121416`; texto principal `#24292D`,
  de apoyo `#5B6670`; fondo `#EFF0F1`, bordes `#DEE0E2`; estados: éxito `#82B536`, advertencia `#CF9F02`,
  información `#388BFF`, error `#DC143C`. Barra lateral en neutros oscuros (`#373D43`). Colores fijos en
  componentes, solo desde estas variables.
