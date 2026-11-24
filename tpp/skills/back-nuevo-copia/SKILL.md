---
name: back-nuevo-copia
description: Crea un microservicio Java nuevo de TPP en el repo actual copiando la estructura de un microservicio existente (Gradle, wrapper, buildspec, config, util, client) y solo los endpoints indicados de un controller, con su service, impl, mapper, request/response, DTOs y tests filtrados a esos métodos. Renombra el proyecto según la carpeta destino, fija el puerto y verifica con Gradle. Uso: /tpp:back-nuevo-copia <ruta-ms-origen> <Controller> <método,...> <puerto>.
argument-hint: "<ruta-ms-origen> <Controller> <método,...> <puerto>"
disable-model-invocation: true
---

# Microservicio nuevo copiando endpoints de otro

Argumentos recibidos: `$ARGUMENTS`

| Argumento | Ejemplo | Uso |
|---|---|---|
| `<ruta-ms-origen>` | `C:\...\Documentario\tpp-ms-neg-documentacion-v.1.0.0` | Microservicio del que se copia. |
| `<Controller>` | `ConocimientoController` | Controller de origen. |
| `<método,...>` | `listarVisor` o `listarVisor,obtenerDetalle` | Métodos del controller que se copian (separados por coma). |
| `<puerto>` | `6131` | `server.port` del nuevo ms. |

**Nombre del nuevo ms** = nombre de la **carpeta destino** (repo actual), p. ej. `tpp-ms-neg-seguimiento-v.1.0.0`. Aplícalo en `settings.gradle` (`rootProject.name`), `application.yaml` (`spring.application.name` y `server.servlet.context-path: /<nombre>`), los `buildspec*.yaml`, `sonar-project.properties` y cualquier otra mención del nombre de origen.

Si el repo destino no está vacío (salvo `.git`/`README`), lista su contenido y pregunta antes de copiar. Si un método no existe en el controller, detente y dilo.

## Pasos

1. **Estructura base** (sin `build/`, `.gradle/`, `bin/`, `out/`, `.git/`, `.idea/`): `build.gradle`, `settings.gradle`, `gradlew`, `gradlew.bat`, `gradle/wrapper/`, `buildspec*.yaml`, `.gitignore`, `.gitattributes`, `.trivyignore`, `Dockerfile` si existe, `src/main/resources/*` y, de `src/main/java/<paquete>/`, la clase `Application`, `config/`, `client/` (config, direccionamiento, utilitarios), `util/` y las clases base o compartidas que use todo el ms. Conserva CRLF y el paquete de origen (p. ej. `com.tpp.ms`). Copia con `cp -r` o `robocopy`, no reescribas a mano.
2. **Endpoints**: crea `<Controller>` solo con los métodos indicados. Copia sus anotaciones exactas (`@RequestMapping`, `@GetMapping`, `@ApiResponse`, logging, `TimeLogger`).
3. **Cadena de dependencias** (solo lo que usan esos métodos, de forma transitiva):
   - interfaz del service y su `Impl`, solo con los métodos llamados;
   - mapper MyBatis, solo con sus `@Select`/`@Results`, más los `@ResultMap` a los que hacen referencia;
   - `model/request`, `model/response`, `dto` y enums o constantes que aparezcan en las firmas, en el cuerpo o en el mapeo;
   - clientes HTTP de `client/` si el método llama a otro ms.

   Revisa con grep que no quede ninguna clase referenciada sin copiar, ni ninguna copiada sin uso.
4. **Tests**: copia los tests del controller, del service impl y del mapper de origen, **filtrados** a los métodos copiados. Incluye sus fixtures y utilidades de test. Mantén los tests base (`ApplicationTests`, `util`) si existen en el origen.
5. **Identidad**:
   - renombra el ms según la carpeta destino (ver arriba);
   - pon `server.port: <puerto>`;
   - busca con grep el nombre y el puerto del origen para no dejar restos.

   El datasource y los secretos siguen por variables de entorno: no inventes valores.
6. **Verifica**: `./gradlew clean build` (incluye tests). En Windows, si falla por loopback, usa `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/tmp/udsock`. Corrige hasta verde. Si existe JaCoCo, revisa que los métodos copiados estén cubiertos (skill `tpp:sonar`).
7. **No hagas commit** ni push.

## Entrega

- Árbol final de `src/main/java` y `src/test/java`.
- Endpoints copiados: método HTTP y ruta completa `http://localhost:<puerto>/<nombre>/...`.
- Nombre, `context-path` y puerto aplicados.
- Resultado real de `./gradlew build`.
- Pendientes: variables de entorno, SSM y la URL que el front debe agregar en sus `environment*.ts`.
