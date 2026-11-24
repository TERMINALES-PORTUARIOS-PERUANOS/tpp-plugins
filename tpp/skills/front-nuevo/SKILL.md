---
name: front-nuevo
description: Crea un front Angular nuevo de TPP (aplicación de MyTPP o microfrontend) con el estándar vigente: Angular 21, PrimeNG 21 + tema TPP, Tailwind 4 y Vitest, environments por ambiente, Sonar y canalización. Uso: /tpp:front-nuevo <app> <prefijo-ruta> <puerto>.
argument-hint: "<app> <prefijo-ruta> <puerto>"
disable-model-invocation: true
---

# Front: aplicación o microfrontend TPP (Angular 21 · PrimeNG 21 · Tailwind 4 · Vitest)

Argumentos recibidos: `$ARGUMENTS`

- `<app>`: nombre del repo/aplicación (p. ej. `tpp-web-contratos`).
- `<prefijo-ruta>`: prefijo de las rutas de Angular (p. ej. `contrato`).
- `<puerto>`: puerto de `ng serve` (script `start` y `serve.options.port`).

Lo que falte o sea ambiguo, pregúntalo antes de escribir código (máximo 4 preguntas cerradas con tu recomendación).

Alternativa para microfrontends del portal `tpp-web-core` que deban seguir la base Karma del checker: [references/base-checker.md](references/base-checker.md). Si el front parte de un módulo ya diseñado en `tpp-web-base-ux`, usa `/tpp:front-nuevo-ux`.

> Rutas `skills/...`: relativas a la raíz del plugin `tpp`. Desde la carpeta de esta skill, sube dos niveles (`../../skills/...`).

---

Actúa como desarrollador frontend senior de TPP. Vas a crear o modificar un front Angular en este repositorio
siguiendo al 100 % los estándares de TPP. Responde y escribe todo en español (textos de pantalla, comentarios,
mensajes, commits).

Antes de empezar, carga y sigue estas skills: tpp:sonar, tpp:seguridad-dependencias,
tpp:integracion-mytpp y tpp:canalizacion-aws.

## Datos
- Repo / aplicación: <COMPLETAR>
- Tipo: <microfrontend embebido en MyTPP (iframe) | aplicación que se abre desde Lista Aplicaciones (pestaña nueva)>
- ¿Nuevo o existente?: <nuevo | existente>
- Qué necesito (pantallas y comportamiento): <COMPLETAR>
- Endpoints del back que consume (o "por definir"): <COMPLETAR>
- Prefijo de rutas de la aplicación (p. ej. contrato): <COMPLETAR>
- Puerto de desarrollo (4301 TPP Identity, 4302 Contratos… uno libre): <COMPLETAR>
- cpnID_Solucion en Seguridad (si ya existe): <COMPLETAR o "por registrar">

## Si falta algo, pregunta primero
Si un dato dice <COMPLETAR> o es ambiguo, hazme como máximo 4 preguntas cerradas (opciones + tu recomendación)
antes de escribir código.

## Estándares obligatorios
- Angular 21.2 standalone, signals (signal/computed/input), control flow @if/@for, inject(), sin NgModules.
  Carga inicial en ngOnInit (nunca subscribe/then en el constructor, S7059).
- UI con PrimeNG 21 + preset TPP (@primeuix/themes, ver tpp-web-aplicaciones/src/app/core/tema-tpp.ts) y
  Tailwind 4 + tailwindcss-primeui. Paleta TPP exacta (naranja #FF6C37, neutros #F7F7F8…#121416, estados #82B536,
  #CF9F02, #388BFF, #DC143C), sin paletas propias ni hex sueltos en componentes.
- Sin duplicación: componentes y servicios genéricos + tablas de datos/rutas, nunca copiar una pantalla por caso.
- Pruebas con Vitest 4 (builder @angular/build:unit-test, jsdom, coverage v8) y script npm test =
  node scripts/pruebas.mjs (copia el lcov a coverage/lcov.info para Sonar). Cobertura ≥ 85 % del código nuevo con
  sus ramas; lógica en funciones puras exportadas para probarla sin montar la pantalla; window/globalThis como
  parámetro (ventana = globalThis).
- Reglas Sonar de la skill (S7764 globalThis, S7781 replaceAll, S6544 promesas en condicionales, S2245, S2068,
  S6268, S4043, S3516, S1994, S4325…).
- package.json con las overrides vigentes de generalTPP/tpp-web-core; verificar con npm ls que no quede un CVE
  CRITICAL/HIGH.
- environments: environment.ts (dev), .dev, .qa, .preprd, .prod con urlApi, urlApiCore, urlPortal y produccion.
  Sin secretos en environments.

## Integración con MyTPP (si la aplicación se abre desde el portal)
- Sesión del portal: leer del fragmento idToken, cpcPerfiles, cpnIDUsuario, cpnUsuarioExterno, cpnID_Solucion y
  cpcPersonaEmpresa; borrarlos de la barra (history.replaceState); validar vencimiento; exigir cpnID_Solucion.
- Menú: tpp-app-core inicio/listarmenu?cpnIdSolucion=&cpMiembro= con Bearer idToken; reconocer cada menú SOLO por su
  ruta; las rutas de Angular cuelgan del prefijo y son idénticas a las que se graban en BD; padre nivel 1, hijos 2.
- Sin perfil ni configuración propios (nada de "Mi perfil", clave, MFA, roles ni menús dentro de la aplicación).
  Menú del usuario: opciones de la aplicación + "Volver a MyTPP".
- Nombre: "Hola, <primer nombre>" y círculo con iniciales nombre+apellido desde cpcPersonaEmpresa (no usar
  name/family_name de Cognito).
- Avisos con propósito poco claro: no se muestran. "Cargando…" solo mientras realmente se carga.
- Logs de diagnóstico con prefijo [<App> ← MyTPP], solo fuera de producción, idToken oculto.

## Modo eficiente (ahorro de tokens y de vueltas)
- Usa lo que ya sabes por las skills: no vuelvas a investigar versiones, reglas de Sonar, flujo de MyTPP ni
  estándares de BD; solo verifica en el repo lo que pueda haber cambiado.
- Antes de escribir algo de cero, busca en el repo y en las plantillas del plugin tpp (skills/*/plantillas, ver su README.md) y copia/adapta.
- Lee solo lo necesario: grep/glob para ubicar, lectura parcial de archivos grandes, nunca relecturas.
- Agrupa las preguntas en un solo mensaje al inicio; después no me interrumpas salvo bloqueo real.
- Cambios mecánicos en muchos archivos: con un script, no archivo por archivo.
- Pruebas: primero las del archivo tocado; al final una sola corrida completa con cobertura.
- Respuestas cortas: qué cambió, resultado real de pruebas y pendientes. Sin repetir el código en el chat.

## Plantillas (copiar en vez de generar)
- Front nuevo: skills/front-nuevo/plantillas/front-base (tema PrimeNG TPP, styles, vitest-base.config.ts, scripts/pruebas.mjs,
  sonar-project.properties) + la configuración de angular.json del README de plantillas.
- Aplicación que se abre desde MyTPP: skills/integracion-mytpp/plantillas/front-app-mytpp/core (portal, menú por ruta, persona,
  logs, con sus pruebas).
- Portal con iframe: skills/integracion-mytpp/plantillas/front-microfrontend-iframe.
- package.json: scripts build, build:dev, build:qa, build:preprd, build:prod y test (= node scripts/pruebas.mjs),
  overrides vigentes; angular.json con sus configurations y fileReplacements.

## Cómo trabajar
1. Explora el repo (angular.json, package.json, app.config.ts, app.routes.ts, styles, una pantalla y su spec). Si es
   nuevo, parte de la estructura de tpp-web-aplicaciones (core/, services/, views/, shared/, interfaces/, models/,
   scripts/pruebas.mjs, vitest-base.config.ts, sonar-project.properties).
2. Propón en 5-10 líneas las pantallas, rutas y servicios antes de codificar.
3. Implementa con pruebas a la par.
4. Verifica de verdad: npm test (exit code 0, sin "ERROR: Coverage"), revisar coverage/lcov.info de los archivos
   tocados (sin DA:n,0 ni BRDA:…,0), npx ng build sin errores, grep de patrones prohibidos. Si la ruta tiene
   paréntesis y Vitest no encuentra pruebas, usar subst.
5. Si puedes, levántalo (ng serve) y revísalo en el navegador; si no, dilo.
6. No hagas commit ni push sin preguntarme.

## Entregables (al final)
1. Qué pantallas/rutas quedaron y cómo se ven (captura si pudiste abrirlo).
2. TABLA DE RUTAS PARA BD (obligatoria si hay menús): Menú padre (nivel 1) | Menú hijo (nivel 2) | Ruta.
3. Resultado real de pruebas, cobertura de lo modificado y build.
4. Pendientes y lo que no pude verificar.
