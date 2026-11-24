---
name: integracion-mytpp
description: Cómo se integra una aplicación con el portal MyTPP y TPP Identity (tpp-web-aplicaciones): sesión del portal (idToken y datos en el fragmento), cpnID_Solucion, nombre de la persona (cpcPersonaEmpresa), menús con tpp-app-core inicio/listarmenu, rutas de menú iguales a las rutas de Angular, niveles de menú, aplicaciones tipo 7, accesos por usuario, reglas de UI (sin perfil propio, paleta TPP, saludo e iniciales) y logs de diagnóstico. Úsala al crear, migrar o corregir cualquier front o back que se abra desde MyTPP, al registrar una aplicación o sus menús, o cuando una aplicación dice "No tiene menús" o no muestra el nombre.
---

# Integración con MyTPP y TPP Identity

## Piezas y puertos (dev local)

| Pieza | Repo | Puerto | Qué hace |
| --- | --- | --- | --- |
| Portal MyTPP (shell) | `tpp-web-core-mytpp` | 4200 | Login Cognito, cabecera, menú del portal; embebe microfrontends en iframe |
| TPP Identity | `tpp-web-aplicaciones` | 4301 | "Lista Aplicaciones", "Administra Aplicaciones", "Auditoría"; abre las aplicaciones |
| Aplicación de negocio | p. ej. Contratos | 4302, 4303… | Se abre en pestaña nueva desde "Lista Aplicaciones" |
| Seguridad (back) | `tpp-ms-sop-gestion_seguridad-v.1.0.0` | API Gateway `…/dev/tpp-ms-sop-gestion_seguridad-v.1.0.0` | Soluciones, menús, formularios, usuarios (SPs `palTBL_SEG_*`) |
| Menú (back) | `tpp-app-core` | API Gateway `…/dev/v1/core/` | `inicio/listarmenu?cpnIdSolucion=&cpMiembro=` |

Cada aplicación usa **su propio puerto** en dev (`angular.json` → `serve.options.port`). Si dos aplicaciones
comparten puerto, "Abrir" abre la otra.

## Soluciones conocidas (`cpnID_Solucion`)

| Solución | Id | Quién pide su menú |
| --- | --- | --- |
| tpp-web-core (portal TPP) | 11 (default del SP) | `listarmenu?cpMiembro=` |
| NVOCC (tpp-web-nvocc-core) | 16 | `listarmenu?cpnIdSolucion=16&cpMiembro=` |
| MyTPP (tpp-web-core-mytpp) | 17 (`environment.idSolucionMytpp`) | `listarmenu?cpnIdSolucion=17&cpMiembro=` |
| Contrato IA | 18 | Contratos, con el id que llega al "Abrir" |

## MyTPP: environment mínimo

Para login, MFA y menú bastan: `production`, `key_token` (clave del idToken en `localStorage`), `lcl_credenciales`
(tpp_credenciales: login y MFA), `app_core` (tpp-app-core) y una URL por microfrontend (`mytpp_lista_aplicaciones`,
`mytpp_administrar_aplicaciones`, `mytpp_auditoria`). Opcionales: `mge_utilitarios_general` (auditoría de acceso),
`validar_documentos_Pendientes`, `cognito_identity_pool_id` + `tpp_ms_sop_aws_rekognition` (liveness facial).
Quitar las que no se usan.

## Flujo de sesión (de punta a punta)

1. MyTPP guarda en su `localStorage`: `idToken`, `cpcPerfiles`, `cpnIDUsuario`, `cpnUsuarioExterno`,
   `cpcPersonaEmpresa` (nombre "APELLIDO_PATERNO APELLIDO_MATERNO NOMBRES").
2. MyTPP embebe TPP Identity con `MytppUrlService.getSecureUrl(urlKey, basePath)`: agrega `idToken` y esos datos como
   parámetros y valida el origen antes de `bypassSecurityTrustResourceUrl` (`// NOSONAR`).
3. TPP Identity los lee (`capturarTokenDeUrl`: URL o, si es el mismo origen, `localStorage`), los guarda en
   `sessionStorage` y los borra de la barra.
4. "Mis aplicaciones": **una sola llamada** a `GET solucion/v1/listar/miembro/{usuario}/tipo/7`
   (SP `palTBL_SEG_MiembroSolucionLst`). "Administra Aplicaciones" usa el mismo endpoint.
5. "Abrir": `globalThis.open(url, '_blank')` con `opener = null` y, en el **fragmento**:
   `#idToken=…&cpcPerfiles=…&cpnUsuarioExterno=0|1&cpnIDUsuario=…&cpnID_Solucion=…&cpcPersonaEmpresa=…`.
   Si la URL ya tiene `#/ruta`, los datos van como `#/ruta?…`.
6. La aplicación, al arrancar (`provideAppInitializer`):
   - lee y borra esos datos (`leerDatosPortal(ventana = globalThis)` → `history.replaceState`);
   - valida que el idToken tenga usuario y no esté vencido (si no: "Su sesión de MyTPP venció…");
   - exige `cpnID_Solucion` (si no: "Abra la aplicación desde «Lista Aplicaciones» de MyTPP");
   - pide su menú: `GET {urlApiCore}inicio/listarmenu?cpnIdSolucion={id}&cpMiembro={usuario}` con
     `Authorization: Bearer {idToken}`;
   - arma el árbol solo con las hojas cuya **ruta** es una pantalla propia; si queda vacío: "No tiene menús de
     <App> asignados en MyTPP. Solicite acceso a Seguridad TI.";
   - abre la sesión con el idToken (el back valida el mismo idToken en cada llamada) y la vence cuando vence el token.
7. "Volver a MyTPP" lleva a `environment.urlPortal`.

El `cpnID_Solucion` **nunca** se deja fijo en el código: llega en la dirección. Cada aplicación tiene el suyo.

## Quién tiene acceso a qué (regla de BD_GEVERANDES)

- El usuario cuenta junto con sus **grupos activos** (`TBL_SEG_GrupoMiembro`; un grupo es también un
  `TBL_SEG_Miembro`).
- Si el usuario o alguno de sus grupos tiene `cpnAdministracion = 1` (p. ej. `GRP_TPP_Administradores`): **todas** las
  soluciones del tipo y todos sus menús.
- Si no: las soluciones con al menos un menú asignado a él o a sus grupos (`TBL_SEG_MiembroSolucionMenu` →
  `TBL_SEG_SolucionMenuFormulario` activo, sin vencer).
- Aplicaciones de IA: `cpnID_SolucionTipo = 7` (constante `TIPO_APLICACION` en TPP Identity).

## Menús: rutas y niveles (directiva)

- **La ruta del menú grabada en BD (`cpcControlador`, que llega como `router`) es la misma ruta del router de
  Angular**, sin barra inicial, bajo un prefijo propio de la aplicación. Ej. Contratos (prefijo `contrato`):
  `contrato/bandeja`, `contrato/contratos`, `contrato/contratos/nuevo`.
- La aplicación reconoce cada menú **solo por la ruta** (sin barras extremas, tildes ni mayúsculas), nunca por el
  nombre. Si la ruta no coincide, el menú no se muestra.
- Menú padre: `cpnNivelMenu = 1`; hijos: `2`. `tpp-app-core` solo arma como padres a los de nivel 1: con nivel 0
  `listarmenu` devuelve `[]` y la aplicación dice "No tiene menús".
- `menu/v1/listar` (`palTBL_SEG_MenuLst`) **no devuelve `cpnNivelMenu`**: al modificar un menú hay que enviar el nivel
  explícitamente (padre 1, hijo 2), nunca reenviar el del listado.
- **Entregable obligatorio**: cada vez que se creen o cambien pantallas, entregar al usuario la tabla a registrar en
  "Administra Aplicaciones → Pantallas y acciones":

  | Menú padre (nivel 1) | Menú hijo (nivel 2) | Ruta (= ruta Angular) |
  | --- | --- | --- |
  | Gestión de Contratos | Mi bandeja | `contrato/bandeja` |

  Inicio (`<prefijo>/inicio`) siempre está disponible y no necesita menú.

## Perfiles de seguridad de una aplicación (roles) · directiva

La aplicación **no administra roles**: los da Seguridad TPP. Al crear o migrar una aplicación (p. ej. un monolito como
Contratos), leer sus roles y permisos y proponer los perfiles a crear en el módulo de seguridad.

- **Nombre**: un perfil (grupo, `TBL_SEG_Miembro` de tipo grupo) por rol: `GRP_TPP_<APP>_<ROL>` en mayúsculas y sin
  tildes (`GRP_TPP_CONTRATOS_ABOGADO`), más `GRP_TPP_<APP>_ADMINISTRADOR`, que reúne administración, supervisión
  (ver todo) y crear solicitudes. El administrador **no** salta las reglas del flujo: aprobar, validar o firmar exige
  estar designado, y nadie aprueba lo que pidió (segregación de funciones).
- **Cómo llegan (verificado 2026-11-19)**: los grupos del módulo de seguridad **no pasan a Cognito**: el idToken
  solo trae el grupo de Cognito que asigna `tpp_credenciales` al registrar al usuario (`cognito:groups = ["tpp_qa_dev"]`
  en desa). Los perfiles de la BD llegan a MyTPP en `cpcPerfiles` (login `v1/mfa/login`), que el navegador puede
  alterar: **nunca autorizar con `cpcPerfiles` de la dirección**. El back los consulta desde el servidor a
  `tpp_credenciales` `GET /v1/acceso/user-config?username=<cognito:username del token validado>` con el mismo idToken
  en `Authorization` (API Gateway exige token; desa: `https://ch13w56388.execute-api.us-east-1.amazonaws.com/dev`),
  campo `cpcPerfiles` separado por comas. Contratos: `seguridad/PerfilesSeguridadTpp.java` (`TPP_PORTAL_URL_PERFILES`;
  vacío = `cognito:groups`). Si el servicio no responde, los roles no cambian.
- **Nombre en el back**: el mismo `user-config` trae `cpcPersonaEmpresa`; el back guarda el nombre corto ("Carlos
  Zarate", `PersonaTpp.nombreCorto`, misma regla que `core/persona.ts`) y descarta el "-" de `name`/`family_name` de
  Cognito. El front, al cargar los roles con `auth/me`, conserva el nombre que recibió de MyTPP (si no, "Hola, -").
- Se calculan en el login de MyTPP (un perfil nuevo llega al volver a iniciar sesión) y lo que llega es la
  **descripción del grupo** (`cpcDescripcionGrupo`), no su código: la descripción de cada grupo debe ser igual al
  código (`GRP_TPP_<APP>_<ROL>`), como los grupos existentes (`GRP_TPP_Administradores`).
- **Back (fuente única)**: una clase utilitaria con el mapeo perfil → roles (Contratos:
  `seguridad/PerfilesContratos.java`: `perfilDe(rol)`, `roles()`, `mapeo()`, `solicitar(roles...)`). Una variable de
  entorno (`TPP_PORTAL_PERFILES_ROLES`) solo para reemplazarlo en un servidor; vacía = el del código.
- **Manda Seguridad TPP**: en cada ingreso (`auth/me`) el usuario queda con **exactamente** los roles de sus perfiles;
  quitar el perfil quita el rol; sin perfiles de la aplicación no tiene roles. El cambio se audita (`ROLES_MYTPP`) y la
  cuenta local de emergencia no se toca.
- **El back valida siempre** antes de ejecutar (rol + estado del registro + si el usuario está asignado) y responde
  403 con un mensaje que dice qué pedir: `"<problema>. Solicite a Seguridad TI el perfil GRP_TPP_<APP>_<ROL> en MyTPP."`
  El front **no decide**: muestra u oculta según los roles que devuelve el back (`auth/me`) y las acciones permitidas
  que calcula el back, y muestra los mensajes de error del back.
- **Front**: utilitario `core/perfiles.ts` (`perfilDe`, `solicitarPerfil`, `avisoSinPerfiles`, `cargarRolesPortal`):
  carga los roles con `auth/me` y, si no tiene ninguno, avisa "No tiene perfiles de <App> asignados en MyTPP…".
- **Menús por perfil coherentes** con lo que el back permite: si se da un menú sin el rol, la pantalla responde "sin
  acceso".
- Lo que un perfil no puede traer (área del validador, nivel del aprobador, abogados disponibles) se configura dentro
  de la aplicación por su administrador; los roles no.
- **Entregable obligatorio** junto con la tabla de rutas: la tabla de perfiles (con sus menús, para asignarlos en el
  módulo de seguridad) y los **dos scripts SQL** (1 menús, 2 perfiles: solo `TBL_SEG_Miembro` + `TBL_SEG_Grupo`)
  generados con las plantillas del plugin tpp (ver skill `tpp:bd-sql`).

  | Perfil | Roles | Qué puede hacer | Menús (rutas) |
  | --- | --- | --- | --- |
  | `GRP_TPP_CONTRATOS_ADMINISTRADOR` | ADMIN, JEFE_LEGAL, AUDITOR, SOLICITANTE | Ver y configurar todo | Todos |
  | `GRP_TPP_CONTRATOS_ABOGADO` | ABOGADO | Trabajar los expedientes asignados | `contrato/bandeja`, `contrato/contratos`, … |

## Registro de una aplicación en TPP Identity

1. "Administra Aplicaciones → Registrar aplicación": nombre, URL (`cpcUrlSolucion`; en dev `http://localhost:430X/`),
   versión (`cpcVersion`), tipo 7.
2. "Pantallas y acciones": padres e hijos con la tabla de rutas de arriba.
3. Crear los perfiles `GRP_TPP_<APP>_<ROL>` (tabla de perfiles), asignarles sus menús y asignar los perfiles a
   los usuarios (o el usuario es administrador por grupo).
4. Verificar con el endpoint de accesos y con `listarmenu` (o el log de diagnóstico de la aplicación).

## Reglas de UI para aplicaciones de MyTPP

- **Sin perfil ni configuración propios**: nada de "Mi perfil", "Mi perfil y seguridad", cambio de clave, MFA,
  configuración de perfil, de roles ni de menús dentro de la aplicación. El menú del usuario tiene solo opciones de la
  aplicación y "Volver a MyTPP".
- **Nombre**: de `cpcPersonaEmpresa`. Los claims `name`/`family_name` de Cognito vienen como "-": no usarlos salvo que
  tengan letras. Mostrar "Hola, <primer nombre>", el nombre corto "<Nombre> <Apellido paterno>" y, en el círculo, las
  iniciales de nombre y apellido ("ZARATE LA CRUZ CARLOS MANUEL" → "Carlos Zarate", "CZ"; respetar apellidos
  compuestos: "DE LA CRUZ PEREZ JUAN" → "Juan de la Cruz", "JC"). Si no llega, mostrar el usuario.
  Referencia: Contratos `core/persona.ts` (`nombreCorto`, `inicialesDe`).
- **Avisos cuyo propósito no esté claro no se muestran** hasta definirlos con el usuario.
- **Indicadores de carga solo mientras realmente se carga** (señal `cargando`), nunca como `@else` por defecto: si no
  se pide nada, no se muestra "Cargando…".
- **Paleta TPP obligatoria** (la de MyTPP y `tpp-web-aplicaciones/src/app/core/tema-tpp.ts`):
  - Primario naranja: 50 `#FFF1EB`, 100 `#FFE2D7`, 200 `#FFC4AF`, 300 `#FFA787`, 400 `#FF895F`, **500 `#FF6C37`**,
    600 `#CC562C`, 700 `#994121`, 800 `#662B16`, 900 `#33160B`.
  - Neutros: `#F7F7F8`, `#EFF0F1`, `#DEE0E2`, `#BDC2C6`, `#9DA3A9`, `#7C858D`, `#5B6670`, `#49525A`, `#373D43`,
    `#24292D`, `#121416`.
  - Texto principal `#24292D`, de apoyo `#5B6670`; fondo `#EFF0F1`; bordes `#DEE0E2`; superficie `#FFFFFF`.
  - Estados: éxito `#82B536`, advertencia `#CF9F02`, información `#388BFF`, error `#DC143C`.
  - Barra lateral en neutros oscuros (`#373D43`, hover `#49525A`, activo `#5B6670`, acento naranja).
  - Tipografía: "Corporate S BQ" con alternativa del sistema.
  - En componentes, colores solo desde variables de la paleta (sin hex sueltos).

## Logs de diagnóstico (fuera de producción)

Toda aplicación que se abre desde MyTPP registra en consola, con prefijo propio (p. ej. `[Contratos ← MyTPP]`) y solo
si `!environment.produccion`:

- datos recibidos (cpnID_Solucion, usuario, nombre, perfiles, vencimiento, idToken **oculto**);
- la llamada a `listarmenu` (URL, `cpnIdSolucion`, `cpMiembro`) y su respuesta (opciones y menú armado);
- el motivo exacto cuando no hay menú: "listarmenu no devolvió menús (revise cpnNivelMenu = 1 del padre y permisos)"
  o "devolvió menús pero ninguna ruta coincide" con la lista de rutas recibidas;
- errores de la llamada.

Referencia: Contratos `core/log-portal.ts` (`logPortal`, `tokenOculto`) y `core/portal.ts`. **Plantillas listas para
copiar** (con sus pruebas): carpeta `skills/integracion-mytpp/plantillas/front-app-mytpp/core/` del plugin `tpp`.

## Microfrontend dentro del iframe de MyTPP

- El portal ya muestra cabecera, usuario, reloj y menú: el microfrontend **no** los repite (se detecta con
  `self !== top`).
- Rutas con `withHashLocation()`; la ruta del menú del portal (p. ej. `mytpp/lista-aplicaciones`) es la que se graba
  en BD y la del `basePath` del iframe.
- Aviso de Chrome "Blocked autofocusing on a button element in a cross-origin subframe": solo en local (4200 y 4301
  son orígenes distintos); lo provocan `p-confirmdialog` (`defaultFocus`) y `p-dialog` (`focusOnShow`). En dev, QA y
  prod están en el mismo dominio y no sale. No es un error del guardado.

## Aplicación migrada desplegada en un servidor propio (Docker + nginx)

Caso Contratos (`gestioncontratos.tpp.com.pe`, servidor on-premise): la imagen se construye en la PC y en el servidor
solo se carga. Plantillas en `skills/migrar-app/plantillas/despliegue-onpremise/`.

- **Ambiente del front al compilar**: `Dockerfile` con `ARG FRONT_AMBIENTE` (`produccion` | `desa`) que elige
  `environment.prod.ts` o `environment.desa.ts` (`ng build --configuration production,desa`). El ambiente debe ser el del
  MyTPP que abre la aplicación: `tpp-app-core` y página de inicio de sesión del mismo ambiente que el idToken.
- **PC**: `construir-imagen.ps1 -Version X.Y.Z-tppN -Ambiente desa` → `salida/<app>-X.Y.Z-tppN.tar` y su `.sha256.txt`.
  Cada imagen con etiqueta nueva (no reutilizar).
- **Servidor**: copiar `.tar`, `.sha256.txt`, `docker-compose.yml` y `desplegar.sh` a la carpeta de despliegue y correr
  `./desplegar.sh X.Y.Z-tppN`: verifica la huella, `docker load`, respalda el compose y cambia la etiqueta, recrea solo
  `app` (la BD no se toca), espera `actuator/health/liveness`, comprueba `auth/config` con `PORTAL` y que el contenedor
  lea el JWKS de Cognito, y muestra la vuelta atrás.
- **Configuración**: los secretos los escribe en el `.env` un script desde SSM (`cargar-secretos.sh`, que lo
  **reescribe entero**); la configuración no secreta de MyTPP (`TPP_AUTH_MODOS=LOCAL,PORTAL`, `TPP_PORTAL_ISSUER`,
  `TPP_PORTAL_URL_API_CORE`) va como valor por defecto en el compose. Si se pone en el `.env`, se pierde al regenerarlo.
- **nginx**: HTTPS hacia `127.0.0.1:<puerto>`; el `connect-src` del CSP incluye los orígenes de `tpp-app-core` (dev y
  prod); `/actuator` y Swagger bloqueados hacia afuera.
- **Comprobación**: `curl -s https://<app>/api/v1/auth/config` debe incluir `"PORTAL"`; al abrir desde MyTPP,
  `auth/me` responde 200 con los roles de los perfiles.

## Diagnóstico rápido de problemas ya vistos

| Síntoma | Causa | Qué hacer |
| --- | --- | --- |
| "No tiene menús…" teniendo accesos | Menús con `cpnNivelMenu = 0` o rutas que no coinciden | Revisar log; corregir niveles (1/2) y rutas en BD |
| La aplicación no aparece en "Mis aplicaciones" | Sin menús asignados o `cpcUrlSolucion` vacía | Asignar menús; registrar la URL |
| "Abrir" carga otra aplicación | La URL registrada apunta a un puerto de otra app | Cada app con su puerto; corregir `cpcUrlSolucion` |
| "Hola, -" o "--" en el círculo | Se usó `name`/`family_name` de Cognito (vienen como "-"), o el front reemplazó el usuario con el de `auth/me` al cargar los roles | Usar `cpcPersonaEmpresa`; al refrescar con `auth/me` conservar el nombre de MyTPP; el back toma el nombre de `user-config` |
| Una pantalla muestra `[object Object]` | La plantilla imprime un objeto que devuelve el back (p. ej. reglas `{codigo, texto}`) | Mostrar sus campos (`{{ r.codigo }} · {{ r.texto }}`); revisar cada pantalla migrada contra la respuesta real del back |
| 500 en un endpoint nuevo | Falta `GRANT EXECUTE` del SP al usuario del microservicio | Pedirlo al DBA |
| 504 a los 29 s | Pool de conexiones agotado (p. ej. escaneo ZAP) | Reiniciar la tarea; ver skill de seguridad |
| "Cargando…" infinito | Indicador puesto en `@else` sin nada que cargar | Señal `cargando` |
| El menú se duplica o abre otro | La app pide `listarmenu` sin `cpnIdSolucion` (trae el de la solución 11) | Enviar el id recibido |
| Pide login aunque vengo de MyTPP | No leyó el idToken del fragmento o venció | Revisar el log "Datos recibidos" |
| Admin ve menús "(I)" | El SP da a los administradores también los inactivos | Activar o eliminar el menú |
| Solo se grabó el menú padre | Falló un paso del hijo (formulario, menu-formulario o solucion-menu-formulario) | Orden de registro en skill `tpp:bd-sql` |
| Al "Abrir", el idToken aparece en la dirección y desaparece, y sale "No hay conexión con el servidor" | El navegador bloquea la llamada a `tpp-app-core` (`listarmenu`): el CSP del proxy (nginx/Caddy) o del back tiene `connect-src 'self'` | Agregar el origen de `tpp-app-core` (dev y prod) al `connect-src`; en F12 → Consola aparece "Refused to connect … Content Security Policy" |
| Carga el menú pero toda `/api` responde 401 y `auth/me` deja `roles: []` | El back no acepta el idToken de MyTPP: `GET /api/v1/auth/config` dice `"modos":["LOCAL"]` (falta `PORTAL` o `TPP_PORTAL_ISSUER`) | `TPP_AUTH_MODOS=LOCAL,PORTAL` y `TPP_PORTAL_ISSUER` = `iss` del token; recrear con `docker compose up -d app` (`restart` no relee la configuración). Si un script regenera el `.env` (secretos desde SSM), poner esta configuración no secreta en el compose |
| 401 con `WWW-Authenticate: … Couldn't retrieve remote JWK set` | El back no llega a `cognito-idp.<región>.amazonaws.com` para leer las llaves | Abrir salida HTTPS del servidor/contenedor a Cognito |
| 401 con "Another algorithm expected" | Se validó el idToken como token propio (modo PORTAL apagado o emisor distinto) | Revisar `auth/config` y que `TPP_PORTAL_ISSUER` sea igual al `iss` del token |
| El usuario no ve un perfil recién asignado | Los perfiles se calculan en el login de MyTPP | Cerrar sesión en MyTPP y volver a entrar |
| El perfil llega como "Contrato IA - Administrador" | MyTPP envía la descripción del grupo, no el código | Descripción del grupo = código `GRP_TPP_<APP>_<ROL>` (script 2 de `tpp:bd-sql`) |
| `cpcPerfiles` trae el perfil pero el back responde 403 "Solicite a Seguridad TI el perfil …" y `roles: []` | Los grupos de la BD de seguridad no están en `cognito:groups` del idToken | Configurar `TPP_PORTAL_URL_PERFILES` (tpp_credenciales `user-config`) para que el back los consulte con el idToken |
| `listarmenu` 401 o menús de otra BD abriendo desde MyTPP desa | El front se compiló con el `tpp-app-core` de producción | Compilar con el ambiente del MyTPP que la abre (`FRONT_AMBIENTE=desa` → `environment.desa.ts`) |


> Rutas `skills/...`: relativas a la raíz del plugin `tpp`. Desde la carpeta de esta skill, sube dos niveles (`../../skills/...`).
