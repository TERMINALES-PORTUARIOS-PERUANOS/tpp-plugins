# Plantillas de código ya probado

Código real de los repos TPP que ya pasó pruebas, Sonar y uso real. **Cópialo y adáptalo** en lugar de escribirlo de cero.

| Carpeta | Origen | Para qué |
| --- | --- | --- |
| `front-app-mytpp/core/` | Contratos (`frontend/src/app/core`) | Aplicación que se abre desde "Lista Aplicaciones": sesión de MyTPP, menú por ruta, nombre e iniciales, logs, perfiles (`perfiles.ts`: qué perfil pedir y aviso sin perfiles) |
| `front-microfrontend-iframe/` | `tpp-web-core-mytpp` | Portal que embebe un microfrontend en iframe con validación de origen (S6268) |
| `back-seguridad/` | Contratos (`backend/.../seguridad`) | Perfiles de Seguridad TPP → roles: clase única de perfiles (`PerfilesContratos.java`), consulta de los perfiles a la BD de seguridad vía tpp_credenciales `user-config` con el mismo idToken (`PerfilesSeguridadTpp.java` + prueba con servidor HTTP local), nombre corto desde `cpcPersonaEmpresa` (`PersonaTpp.java`, misma regla que `core/persona.ts`) y sincronización del usuario con exactamente los roles de sus perfiles (`UsuariosPortal.java`) |

## front-app-mytpp/core

| Archivo | Qué hace | Adaptar |
| --- | --- | --- |
| `portal.ts` | Lee la sesión de MyTPP del fragmento, valida, pide `listarmenu`, abre la sesión, logs | Textos (`SIN_MENUS`…), nombre de la app |
| `menu-portal.ts` | Tabla `PANTALLAS` (código, nombre, ruta) y árbol del menú **solo por ruta** | Las pantallas y el prefijo de la nueva aplicación |
| `persona.ts` | `nombreCorto` ("ZARATE LA CRUZ CARLOS MANUEL" → "Carlos Zarate") e `inicialesDe` ("CZ") | Nada |
| `log-portal.ts` | `logPortal` (solo fuera de producción) y `tokenOculto` | El prefijo `[Contratos ← MyTPP]` |
| `*.spec.ts` | Pruebas con cobertura completa | Lo mismo que el archivo |

Dependencias que la aplicación debe tener (en Contratos están en `api.ts`, `models.ts` y `sesion.ts`):

```ts
// api.ts
export function urlListarMenu(urlApiCore = environment.urlApiCore): string {
  return `${urlApiCore.replace(/\/+$/, '')}/inicio/listarmenu`;
}
listarMenu(cpnIdSolucion: number, cpMiembro: string, idToken: string, urlApiCore = environment.urlApiCore) {
  const params = new HttpParams().set('cpnIdSolucion', cpnIdSolucion).set('cpMiembro', cpMiembro);
  return this.http.get<OpcionMenu[]>(urlListarMenu(urlApiCore), { params, headers: new HttpHeaders({ Authorization: `Bearer ${idToken}` }) });
}
// models.ts: OpcionMenu { descripcion?, router?, submenu?, cpnOrdenMenu?, orden?, cpcMenuIcono? }, MenuPadre, MenuHijo, Usuario
// sesion.ts (SesionService): errorPortal = signal<string>(''); iniciarPortal(idToken, usuario, arbol); claimsDe(); expiraDe(); mensajeError()
// app.config.ts: provideAppInitializer(() => iniciarDesdePortal())
// environment: { produccion, urlApiCore, urlPortal, soloPortal: true }
```

## front-microfrontend-iframe

`mytpp-url.service.ts`: arma la URL del iframe con `idToken` y los datos de sesión (`cpcPerfiles`, `cpnIDUsuario`,
`cpnUsuarioExterno`, `cpcPersonaEmpresa`), valida el origen contra el `environment` y solo entonces llama a
`bypassSecurityTrustResourceUrl(url); // NOSONAR` en un método privado. Un solo servicio y un solo componente para
todos los microfrontends: nunca uno por pantalla (duplicación).
