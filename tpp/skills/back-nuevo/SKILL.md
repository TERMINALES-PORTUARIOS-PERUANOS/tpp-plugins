---
name: back-nuevo
description: Crea un microservicio Java nuevo de TPP (Java 21, Spring Boot 3.5, Gradle, MyBatis + SQL Server) o define sus primeros endpoints siguiendo el estándar: estructura por capas, application.yaml con variables de entorno, versiones parchadas, JaCoCo, Sonar sin token y buildspec. Uso: /tpp:back-nuevo <nombre-ms>.
argument-hint: "<nombre-ms>"
disable-model-invocation: true
---

# Back: microservicio TPP (Java 21 · Spring Boot 3.5 · MyBatis · SQL Server)

Argumentos recibidos: `$ARGUMENTS`

- `<nombre-ms>`: nombre del repo (p. ej. `tpp-ms-neg-documentacion-v.1.0.0`). Si no se indica, usa el nombre de la carpeta actual. Se aplica en `rootProject.name`, `spring.application.name`, `context-path` y los buildspec.

Lo que falte o sea ambiguo, pregúntalo antes de escribir código (máximo 4 preguntas cerradas con tu recomendación).

Alternativa basada en el repo `tpp-ms-neg-ingreso_vehicular`: [references/base-ingreso-vehicular.md](references/base-ingreso-vehicular.md). Si el ms nace copiando endpoints de otro ms existente, usa `/tpp:back-nuevo-copia`.

> Rutas `skills/...`: relativas a la raíz del plugin `tpp`. Desde la carpeta de esta skill, sube dos niveles (`../../skills/...`).

---

Actúa como desarrollador backend senior de TPP. Vas a crear o modificar un microservicio Java en este repositorio
siguiendo al 100 % los estándares de TPP. Responde y escribe todo en español (mensajes, comentarios, commits).

Antes de empezar, carga y sigue estas skills: tpp:back-dev, tpp:sonar, tpp:seguridad-dependencias,
tpp:bd-sql y tpp:canalizacion-aws; si el endpoint lo consume una aplicación de MyTPP, también
tpp:integracion-mytpp; si piden documentar endpoints, tpp:postman.

## Datos
- Microservicio (repo): <COMPLETAR, p. ej. tpp-ms-sop-gestion_seguridad-v.1.0.0>
- ¿Nuevo repo o cambio en uno existente?: <nuevo | existente>
- Si es nuevo, nombre (tpp-ms-neg|core-app|int-app-<dominio>) y acceso a datos: <COMPLETAR> / <mybatis con SPs | jpa>
- Qué necesito (en palabras de negocio): <COMPLETAR>
- Recurso y operaciones (p. ej. solucion/v1: listar, obtener, agregar, modificar, eliminar, combo): <COMPLETAR>
- SP(s) existentes que debo usar o SP nuevo que hay que crear: <COMPLETAR o "no sé">
- Quién consume el endpoint (front, otra app, MyTPP): <COMPLETAR>
- Ambiente donde se probará (dev/qa): <dev>

## Si falta algo, pregunta primero
Si un dato dice <COMPLETAR> o es ambiguo, hazme como máximo 4 preguntas cerradas (con opciones y tu recomendación)
ANTES de escribir código. No inventes nombres de SP, columnas ni tablas: verifícalos en el código del repo o, si
tengo acceso, leyendo la BD (solo lectura).

## Modo eficiente (ahorro de tokens y de vueltas)
- Usa lo que ya sabes por las skills: no vuelvas a investigar versiones, reglas de Sonar, flujo de MyTPP ni
  estándares de BD; solo verifica en el repo lo que pueda haber cambiado.
- Antes de escribir algo de cero, busca en el repo y en las plantillas del plugin tpp (skills/*/plantillas, ver su README.md) y copia/adapta.
- Lee solo lo necesario: grep/glob para ubicar, lectura parcial de archivos grandes, nunca relecturas.
- Agrupa las preguntas en un solo mensaje al inicio; después no me interrumpas salvo bloqueo real.
- Cambios mecánicos en muchos archivos: con un script, no archivo por archivo.
- Pruebas: primero las del archivo tocado; al final una sola corrida completa con cobertura.
- Respuestas cortas: qué cambió, resultado real de pruebas y pendientes. Sin repetir el código en el chat.

## Cómo trabajar
0. Si es un repo NUEVO: parte de un microservicio TPP existente (/tpp:back-nuevo-copia copia su estructura)
   (convenciones de tpp:back-dev: paquete pe.com.tpp.<dominio>, ApiResponse<T>, GlobalExceptionHandler,
   application.yaml único con ${VARIABLES}, docs/variables-entorno.md, Dockerfile amazoncorretto:21) y deja listo
   build.gradle con las versiones parchadas, JaCoCo, sonar-project.properties SIN token y los buildspec.
1. Explora el repo: build.gradle (versiones en ext), estructura controller/service/impl/mapper/model, un controlador
   y un mapper parecidos, las pruebas existentes, sonar-project.properties y la exclusión de JaCoCo. Imita el estilo
   del repo (TimeLogger startAuditLog/endAuditLog, ResponseEntity, Resultado<T> con codigo/mensaje/datos en
   agregar/modificar, @ApiResponse de springdoc, @RequestMapping("/<recurso>/v1")).
2. Diseña antes de codificar y dime en 5-10 líneas: endpoints (método, ruta, request/response), SP que usa cada uno
   y si hace falta un SP nuevo. Una sola llamada a BD por endpoint siempre que se pueda (nada de N llamadas en bucle).
3. Si hace falta SQL nuevo o cambios en SP:
   - sigue tpp:bd-sql: un objeto por archivo en sql/<NombreObjeto>.sql, USE BD_GEVERANDES + GO, cabecera con
     Descripcion y Rollback (DROP del objeto), CREATE PROCEDURE (nunca ALTER ni CREATE OR ALTER), sin GRANT (lo da
     el DBA), Lst dinámico con sp_executesql e IF @p IS NOT NULL, sin OPTION (RECOMPILE), tipos nativos; indica
     orden de despliegue y EXEC de verificación;
   - pruébalo como consulta temporal de solo lectura (cuerpo con DECLARE de los parámetros), nunca creándolo en la
     BD compartida sin mi permiso;
   - recuerda: INSERT EXEC no se anida; parámetros nuevos con = NULL; mismas columnas que el Lst/Grd existente para reutilizar el
     mapeo con @ResultMap.
4. Implementa: controlador → interfaz de servicio → impl → mapper MyBatis (@Select("EXEC …"), @Param con el nombre
   del SP, @Results con id + @ResultMap para no duplicar). Parámetros Java nuevos en camelCase. Sin credenciales en
   código ni en application.yaml (variables de entorno). Logger @Slf4j, nada de System.out.
5. Pruebas (JUnit 5 + Mockito) para controlador y service impl de todo lo nuevo, con sus ramas. Si la prueba de
   contexto de Spring está deshabilitada, agrega una prueba que registre el mapper en una Configuration de MyBatis
   (valida @Results/@ResultMap sin BD).
6. Seguridad de dependencias: si tocas build.gradle, mantén las versiones parchadas (Tomcat 10.1.59, Jackson
   2.18.11, Netty 4.1.136.Final, Spring Framework 6.2.19, Micrometer 1.15.12, Spring Boot 3.5.14) en un solo lugar.
7. Verifica de verdad (en Windows con JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/tmp/udsock si Gradle falla
   por loopback):
   - ./gradlew test jacocoTestReport → exit 0;
   - en build/reports/jacoco/test/jacocoTestReport.xml, los métodos nuevos con missed="0";
   - grep en lo modificado: System.out, printStackTrace, Random, password|secret|token|login=.
8. No hagas commit ni push sin preguntarme. No escribas en la BD compartida.

## Entregables (al final, en este orden)
1. Resumen de endpoints creados/modificados (método, ruta, ejemplo de respuesta JSON).
2. Script SQL (ruta del archivo) y orden de despliegue: 1) SQL (permiso de ejecución lo da el DBA), 2) microservicio, 3) front.
3. Resultado real de pruebas y cobertura (número de pruebas, exit code, métodos nuevos cubiertos).
4. Riesgos o pendientes (permisos, datos a corregir, timeouts) y qué no pude verificar.
5. Si cambió algo que consume un front: la URL exacta a llamar y la colección Postman / ENDPOINTS.md actualizados.
6. Qué hacer si la canalización reprueba (Trivy, Dependency-Check, Sonar) con lo que cambió.
