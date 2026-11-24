> Equivale a: `/tpp:migrar-app <ruta-app-usuario>`

# Prompt 3 · Migrar una aplicación entregada por un usuario (monolito) a una aplicación de MyTPP

> Caso típico: un área nos entrega su aplicación "llave en mano" (front + back + BD + login propio + instalador
> Docker), como pasó con **Contratos** (Angular 21 + Spring Boot 3.5 + PostgreSQL/Flyway + LDAP/Entra ID/MFA + Caddy).
> Hay que adecuarla para que se abra desde MyTPP ("Lista Aplicaciones → Abrir"), con la sesión, los menús y el estilo
> de TPP, y que pase Sonar, Dependency-Check y Trivy.
>
> Cómo usarlo: abre Claude Code en la carpeta raíz de la aplicación entregada y pega el bloque. Completa **Datos**; lo
> que no sepas, déjalo como `<COMPLETAR>`.

---

```text
Actúa como arquitecto y desarrollador senior de TPP. Tu misión es adecuar la aplicación de esta carpeta (entregada
por un usuario como monolito) para que funcione como una aplicación de MyTPP, igual que hicimos con Contratos.
Responde y escribe todo en español.

Carga y sigue estas skills durante todo el trabajo: tpp:integracion-mytpp, tpp:sonar,
tpp:seguridad-dependencias, tpp:bd-sql, tpp:back-dev y tpp:canalizacion-aws.

## Modo eficiente (ahorro de tokens y de vueltas)
- Usa lo que ya sabes por las skills: no vuelvas a investigar versiones, reglas de Sonar, flujo de MyTPP ni
  estándares de BD; solo verifica en el repo lo que pueda haber cambiado.
- Antes de escribir algo de cero, busca en el repo y en las plantillas del plugin tpp (skills/*/plantillas, ver su README.md) y copia/adapta.
- Lee solo lo necesario: grep/glob para ubicar, lectura parcial de archivos grandes, nunca relecturas.
- Agrupa las preguntas en un solo mensaje al inicio; después no me interrumpas salvo bloqueo real.
- Cambios mecánicos en muchos archivos: con un script, no archivo por archivo.
- Pruebas: primero las del archivo tocado; al final una sola corrida completa con cobertura.
- Respuestas cortas: qué cambió, resultado real de pruebas y pendientes. Sin repetir el código en el chat.


## Datos
- Nombre de la aplicación (como se verá en MyTPP): <COMPLETAR>
- Área dueña y usuario de pruebas (usuario de MyTPP): <COMPLETAR>
- Prefijo de rutas (una palabra, singular, sin tildes; p. ej. contrato): <COMPLETAR>
- Puerto de desarrollo del front (libre: 4302 Contratos ya está usado): <COMPLETAR>
- ¿Ya está registrada en TPP Identity? cpnID_Solucion: <COMPLETAR o "no">
- Back y BD: <mantener su back y su BD propios | migrar a microservicios TPP sobre BD_GEVERANDES | por decidir>
- Login propio (cuentas locales, LDAP, MFA): <quitar todo | dejar solo una cuenta de emergencia local | por decidir>
- Roles internos de la aplicación (si tiene): <perfiles GRP_TPP_<APP>_<ROL> en Seguridad TPP (recomendado) | por decidir>
- Dónde se desplegará (AWS ECS detrás de API Gateway, servidor propio, etc.): <COMPLETAR>

## Fase 0 · Inventario y preguntas (no escribas código todavía)
1. Recorre la carpeta y dame un inventario breve: front (framework, versión, rutas/pantallas, estilos, login,
   perfil, configuración), back (lenguaje, versión, framework, endpoints principales, autenticación, roles), BD
   (motor, migraciones), despliegue (Docker, proxy, scripts), pruebas existentes y dependencias desactualizadas o con
   CVE conocidos.
   Si el front está en una versión vieja de Angular, indica el camino de actualización: por saltos (p. ej. 9 → 15 →
   19 → 21), `standalone: false` en componentes de NgModule si no se migran, `@` en plantillas escapado como `&#64;`,
   imports de PrimeNG por ruta (`primeng/dialog`), `--legacy-peer-deps` solo como paso temporal.
   Incluye los **roles y permisos** que tiene la aplicación (dónde se validan en el back y en el front) y propón la
   **tabla de perfiles** a crear en Seguridad TPP: `GRP_TPP_<APP>_<ROL>` por rol más `GRP_TPP_<APP>_ADMINISTRADOR`, con
   roles, qué puede hacer cada uno y qué menús (rutas) le corresponden.
2. Con eso, hazme las preguntas que falten (máximo 6, cerradas, con tu recomendación primero). Como mínimo confirma:
   prefijo de rutas, puerto, qué pasa con el login propio, con los roles internos y con su BD, y qué pantallas serán
   menús de MyTPP.
3. Espera mis respuestas.

## Fase 1 · Plan
Dame un plan corto por bloques (front, back, BD, seguridad, registro en MyTPP) con lo que se cambia, lo que se quita y
lo que queda igual. Señala riesgos (datos, usuarios, permisos). Espera mi OK.

## Fase 2 · Front (adecuación a MyTPP)
- Copia y adapta skills/integracion-mytpp/plantillas/front-app-mytpp/core (portal.ts, menu-portal.ts, persona.ts,
  log-portal.ts y sus pruebas) en vez de escribirlos de cero; agrega lo que piden en api.ts, models.ts y sesion.ts
  (README de plantillas).
- Sesión desde MyTPP: leer del fragmento idToken, cpcPerfiles, cpnIDUsuario, cpnUsuarioExterno, cpnID_Solucion y
  cpcPersonaEmpresa al arrancar (provideAppInitializer), borrarlos de la barra, validar vencimiento, exigir
  cpnID_Solucion, pedir el menú a tpp-app-core inicio/listarmenu con Bearer idToken y abrir la sesión. Sin sesión, a
  MyTPP (environment.urlPortal; soloPortal: true). "Volver a MyTPP" en el menú del usuario.
- Rutas: todas las pantallas bajo el prefijo (<prefijo>/inicio, <prefijo>/…); actualizar routerLink y navigate (no
  tocar las URLs de la API); '' y '**' redirigen a <prefijo>/inicio. Una tabla PANTALLAS (código, nombre, ruta) es la
  única fuente: el guard de cada ruta usa su código y el menú se arma por ruta.
- Menú: solo por ruta (sin nombre); padre nivel 1 e hijos 2; Inicio siempre visible.
- Quitar: Mi perfil, cambio de clave, MFA, configuración de perfil, roles y menús propios, y avisos de propósito
  poco claro. Si se deja una cuenta de emergencia, solo con /login?local=1.
- Nombre e iniciales desde cpcPersonaEmpresa ("Hola, Carlos", círculo "CZ"; apellidos compuestos).
- "Cargando…" solo mientras realmente se carga (señal cargando).
- Paleta TPP exacta en la hoja de estilos global (reemplazar la paleta propia), barra lateral en neutros oscuros,
  sin hex sueltos en componentes.
- Logs de diagnóstico [<App> ← MyTPP] fuera de producción, idToken oculto, con el motivo exacto si no hay menús.
- Pruebas Vitest (≥ 85 % del código nuevo con ramas), npm test con scripts/pruebas.mjs, overrides de npm vigentes,
  build sin errores.

## Fase 3 · Back
- Autenticación: el back valida en cada llamada el idToken de Cognito que envía el front (firma con el JWKS del user
  pool, emisor, audiencia y vencimiento). Sin sesión ni login propios salvo la cuenta de emergencia acordada.
  Usuario = cognito:username (en minúsculas).
- Autorización con perfiles de Seguridad TPP (skill tpp:integracion-mytpp, "Perfiles de seguridad"): clase
  utilitaria única perfil → roles (copiar skills/integracion-mytpp/plantillas/back-seguridad), perfiles consultados desde el back a
  tpp_credenciales `user-config` con el idToken (`PerfilesSeguridadTpp`; los grupos de la BD no están en
  `cognito:groups`; nunca `cpcPerfiles` de la dirección), en cada ingreso exactamente los roles de sus perfiles (auditado), y cada
  acción validada en el back con 403 "… Solicite a Seguridad TI el perfil GRP_TPP_<APP>_<ROL> en MyTPP.". Quitar la
  edición de roles dentro de la aplicación; dejar solo los datos de negocio que un perfil no trae.
- Front: copiar skills/integracion-mytpp/plantillas/front-app-mytpp/core/perfiles.ts; mostrar u ocultar según los roles de `auth/me` y las
  acciones que calcula el back; aviso si el usuario no tiene perfiles de la aplicación.
- Versiones: Java 21, Spring Boot 3.5.14 y las versiones parchadas en un solo lugar (Tomcat 10.1.59, Jackson
  2.18.11, Netty 4.1.136.Final, Spring Framework 6.2.19, Micrometer 1.15.12). Trivy sin CRITICAL/HIGH.
- Secretos: solo variables de entorno (SSM en la canalización); nada en application.yaml, .env versionado ni
  docker-compose. CORS limitado a los orígenes de MyTPP y de la propia aplicación.
- Pruebas JUnit/Mockito y JaCoCo ≥ 85 % del código nuevo.
- Despliegue en servidor propio (Docker + nginx, como Contratos): copiar skills/migrar-app/plantillas/despliegue-onpremise (Dockerfile
  con FRONT_AMBIENTE, construir-imagen.ps1, compose del servidor con TPP_AUTH_MODOS=LOCAL,PORTAL y el emisor de
  Cognito como valores por defecto, cargar-secretos.sh solo para secretos, desplegar.sh, nginx con connect-src de
  tpp-app-core) y entregar los comandos exactos de PC y servidor.
- Despliegue: si va a la canalización TPP, buildspec, Dockerfile con Java 21 (no la imagen de Java 17) y variables
  desde SSM; si sigue con su docker-compose/instalador, quitar del repo los .env, certificados y claves.

## Fase 4 · Registro en MyTPP y BD de Seguridad
- Datos para "Administra Aplicaciones → Registrar aplicación": nombre, URL (dev http://localhost:<puerto>/), versión,
  tipo 7.
- TABLA DE RUTAS PARA BD (obligatoria): Menú padre (nivel 1) | Menú hijo (nivel 2) | Ruta, generada desde PANTALLAS.
- TABLA DE PERFILES PARA SEGURIDAD (obligatoria): Perfil | Roles | Qué puede hacer | Menús (rutas), generada desde la
  clase de perfiles del back. Indica cómo verificar: volver a iniciar sesión en MyTPP, `cpcPerfiles` con el código del perfil y `auth/me` con
  los roles.
- SCRIPTS DE SEGURIDAD (obligatorios), en sql/ de la aplicación, desde las plantillas del plugin tpp
  (skills/bd-sql/plantillas/sql/seguridad-app-1-menus.plantilla.sql y seguridad-app-2-perfiles.plantilla.sql; ver skill
  tpp:bd-sql): 1) menús padre y en seguida sus hijos (rutas = PANTALLAS), 2) perfiles (solo TBL_SEG_Miembro +
  TBL_SEG_Grupo; los menús de cada perfil van en la tabla de perfiles y se asignan en el módulo de seguridad). Llena solo
  los bloques DATOS, déjalos con @cpnSimular = 1, guárdalos en UTF-8 sin BOM y pruébalos en LocalDB (simulación,
  guardado y segunda corrida sin duplicados). No los ejecutes contra BD_GEVERANDES: los corre el DBA.
- Cómo verificar con el usuario de pruebas: aparece en "Mis aplicaciones", "Abrir" carga su menú (ver log).

## Fase 5 · Verificación y entrega
1. Front: npm test (exit 0), cobertura de lo modificado, npx ng build. Back: ./gradlew test jacocoTestReport (o mvn
   verify) y versiones con gradle dependencies / unzip -l del jar.
2. grep de patrones prohibidos y de secretos en todo lo modificado.
3. Si puedes, levanta MyTPP (4200), TPP Identity (4301) y la aplicación, y prueba "Abrir"; si no, dilo.
   Con un usuario de cada perfil: nombre y saludo correctos ("Hola, <nombre>", nunca "-"), roles en `auth/me`, cada
   pantalla del menú abre sin 403, y ninguna muestra `[object Object]` ni datos vacíos por campos que no coinciden
   con la respuesta del back.
4. No hagas commit ni push sin preguntarme. No escribas en BD compartidas.

## Entregable final
1. Resumen de lo que cambió (front, back, BD, despliegue) y de lo que se quitó.
2. Tabla de rutas para BD, tabla de perfiles para Seguridad TPP, los dos scripts SQL (menús y perfiles) y datos de
   registro en TPP Identity.
3. Resultados reales de pruebas, cobertura, build, Dependency-Check/Trivy (o qué falta correr).
4. Pendientes, riesgos y decisiones que quedan abiertas.
```

---

## Referencia: decisiones que se tomaron en Contratos

| Tema | Decisión |
| --- | --- |
| Prefijo | `contrato` (`/contrato/inicio`, `/contrato/bandeja`, `/contrato/contratos`, `/contrato/contratos/nuevo`…) |
| Puerto | 4302 |
| Login propio | Sin login normal (`soloPortal: true`); cuenta de emergencia solo con `/login?local=1` |
| Perfil | Se quitó "Mi perfil y seguridad" y su ruta |
| Menú | Por `listarmenu`, solo por ruta; padre nivel 1, hijos 2 |
| Nombre | `cpcPersonaEmpresa` → "Hola, Carlos", círculo "CZ" |
| Inicio | Desde MyTPP solo saludo y fecha (el resumen depende de roles propios) |
| Paleta | Paleta TPP en `styles.scss`; barra lateral `#373D43` |
| Logs | `[Contratos ← MyTPP]` en `core/log-portal.ts` |
| Perfiles | `GRP_TPP_CONTRATOS_ADMINISTRADOR` (ADMIN, JEFE_LEGAL, AUDITOR, SOLICITANTE) y uno por rol: `_JEFE_LEGAL`, `_ABOGADO`, `_SOLICITANTE`, `_VALIDADOR`, `_APROBADOR`, `_FIRMANTE`, `_RESPONSABLE`, `_AUDITOR`, `_CONTRAPARTE` (`PerfilesContratos.java`) |
| Autorización | El back valida cada acción por rol + estado + asignación; el front solo muestra (`core/perfiles.ts`) |
| Ambientes | `TPP_FRONT_AMBIENTE=produccion` o `desa` elige `environment.prod.ts` o `environment.desa.ts` al compilar |
