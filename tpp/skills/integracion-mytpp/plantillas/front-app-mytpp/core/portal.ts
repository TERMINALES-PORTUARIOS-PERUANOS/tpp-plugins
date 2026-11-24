import { inject } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { Api, urlListarMenu } from './api';
import { logPortal, tokenOculto } from './log-portal';
import { arbolDe } from './menu-portal';
import { OpcionMenu, Usuario } from './models';
import { nombreCorto } from './persona';
import { SesionService, claimsDe, expiraDe, mensajeError } from './sesion';

/** Datos que MyTPP (tpp-web-aplicaciones, botón «Abrir») agrega a la dirección de Contratos. */
const DATOS_PORTAL = ['idToken', 'cpcPerfiles', 'cpnIDUsuario', 'cpnUsuarioExterno', 'cpnID_Solucion', 'cpcPersonaEmpresa'] as const;

/**
 * cpnIdSolucion: id de la aplicación en Seguridad TPP; con él se cargan sus menús.
 * cpcPersonaEmpresa: nombre de la persona como lo muestra MyTPP («APELLIDOS NOMBRES»).
 */
export interface DatosPortal { idToken: string; cpcPerfiles: string | null; cpnIdSolucion: number | null; cpcPersonaEmpresa: string | null; }

/** Ventana con dirección e historial (globalThis o un doble en pruebas). */
export interface VentanaPortal {
  location: { href: string };
  history: { state: unknown; replaceState(estado: unknown, titulo: string, url: string): void };
}

export const SIN_SOLUCION = 'Abra Contratos desde «Lista Aplicaciones» de MyTPP.';
export const SESION_VENCIDA = 'Su sesión de MyTPP venció. Ingrese nuevamente al portal.';
/** Sin menús de Contratos asignados en MyTPP no se abre la sesión. */
export const SIN_MENUS = 'No tiene menús de Contratos asignados en MyTPP. Solicite acceso a Seguridad TI.';

/**
 * Lee el idToken y los perfiles del fragmento (#idToken=…, #/ruta?idToken=…) o de la consulta (?idToken=…) y los
 * borra de la barra de direcciones para que no queden en el historial ni se copien con el enlace.
 */
export function leerDatosPortal(ventana: VentanaPortal = globalThis): DatosPortal | null {
  const url = new URL(ventana.location.href);
  const fragmento = url.hash.replace(/^#/, '');
  const corte = fragmento.indexOf('?');
  const soloDatos = corte < 0 && fragmento.includes('=');
  let rutaHash = fragmento;
  let consultaHash = '';
  if (corte >= 0) {
    rutaHash = fragmento.slice(0, corte);
    consultaHash = fragmento.slice(corte + 1);
  } else if (soloDatos) {
    rutaHash = '';
    consultaHash = fragmento;
  }
  const enHash = new URLSearchParams(consultaHash);
  const valores = new Map<string, string>();
  for (const clave of DATOS_PORTAL) {
    const valor = enHash.get(clave) ?? url.searchParams.get(clave);
    if (valor !== null) valores.set(clave, valor);
    enHash.delete(clave);
    url.searchParams.delete(clave);
  }
  if (valores.size === 0) return null;
  const resto = enHash.toString();
  url.hash = resto ? `${rutaHash}?${resto}` : rutaHash;
  ventana.history.replaceState(ventana.history.state, '', url.toString());
  const idToken = valores.get('idToken');
  const solucion = Number(valores.get('cpnID_Solucion'));
  if (!idToken) return null;
  return {
    idToken, cpcPerfiles: valores.get('cpcPerfiles') ?? null, cpnIdSolucion: solucion > 0 ? solucion : null,
    cpcPersonaEmpresa: valores.get('cpcPersonaEmpresa') ?? null,
  };
}

/** cpcPerfiles de MyTPP: arreglo JSON o lista separada por comas. */
export function perfilesDe(texto: string | null): string[] {
  if (!texto) return [];
  try {
    const valor: unknown = JSON.parse(texto);
    if (Array.isArray(valor)) return valor.map(String);
  } catch {
    // No es JSON: lista separada por comas
  }
  return texto.split(',').map(p => p.trim()).filter(Boolean);
}

/**
 * Usuario de Contratos con el idToken de MyTPP. El nombre es el de la persona que envía MyTPP (cpcPersonaEmpresa,
 * «Carlos Zarate»); si no llegó, el del token si tiene letras (Cognito puede traer «-») y, si no, el usuario.
 */
export function usuarioDe(idToken: string, perfiles: string[], personaEmpresa: string | null = null): Usuario | null {
  const c = claimsDe(idToken);
  const username = String(c?.['cognito:username'] ?? c?.['sub'] ?? '').toLowerCase();
  if (!username) return null;
  // El token trae nombre y apellido por separado: se ordenan como cpcPersonaEmpresa (APELLIDOS NOMBRES)
  const delToken = nombreCorto([c?.['family_name'], c?.['given_name'] ?? c?.['name']].filter(Boolean).join(' '));
  const nombre = nombreCorto(personaEmpresa) || delToken;
  return {
    id: '', username, nombre: nombre || username, email: (c?.['email'] as string) ?? undefined, origen: 'PORTAL',
    roles: [], perfiles, activo: true, mfaActivo: false, bloqueado: false,
  };
}

/**
 * Al arrancar (provideAppInitializer), sin pasar por el backend de Contratos: si se abrió desde MyTPP toma el idToken
 * (usuario, perfiles y vencimiento) y pide el menú igual que MyTPP: tpp-app-core inicio/listarmenu?cpnIdSolucion=
 * &cpMiembro= con ese idToken. El backend solo atiende las opciones de cada pantalla (con el mismo idToken).
 * Si algo falla, el ingreso muestra el motivo y el enlace para volver al portal.
 */
export async function iniciarDesdePortal(ventana: VentanaPortal = globalThis): Promise<void> {
  const datos = leerDatosPortal(ventana);
  if (!datos) {
    logPortal('No llegó idToken de MyTPP en la dirección: no se abre sesión desde el portal.');
    return;
  }
  const sesion = inject(SesionService);
  const api = inject(Api);
  const usuario = usuarioDe(datos.idToken, perfilesDe(datos.cpcPerfiles), datos.cpcPersonaEmpresa);
  const expira = expiraDe(datos.idToken);
  logPortal('Datos recibidos de MyTPP', {
    cpnID_Solucion: datos.cpnIdSolucion, usuario: usuario?.username ?? null, nombre: usuario?.nombre ?? null, perfiles: perfilesDe(datos.cpcPerfiles),
    expira: expira === null ? null : new Date(expira).toISOString(), idToken: tokenOculto(datos.idToken),
  });
  if (!usuario || expira === null || expira <= Date.now()) {
    logPortal('idToken sin usuario o vencido.');
    sesion.errorPortal.set(SESION_VENCIDA);
    return;
  }
  if (!datos.cpnIdSolucion) {
    logPortal('No llegó cpnID_Solucion: la aplicación debe abrirse desde «Lista Aplicaciones» de MyTPP.');
    sesion.errorPortal.set(SIN_SOLUCION);
    return;
  }
  logPortal('GET inicio/listarmenu', { url: urlListarMenu(), cpnIdSolucion: datos.cpnIdSolucion, cpMiembro: usuario.username });
  try {
    const opciones = (await firstValueFrom(api.listarMenu(datos.cpnIdSolucion, usuario.username, datos.idToken))) ?? [];
    const arbol = arbolDe(opciones);
    logPortal('Respuesta de inicio/listarmenu', { opciones, menuDeContratos: arbol });
    if (arbol.length === 0) {
      logPortal(opciones.length === 0
        ? 'listarmenu no devolvió menús: revise que el usuario tenga menús de esta solución y que el menú padre tenga cpnNivelMenu = 1 (hijos 2).'
        : 'listarmenu devolvió menús, pero ninguna ruta coincide con una pantalla de Contratos.', { rutas: rutasDe(opciones) });
      sesion.errorPortal.set(SIN_MENUS);
      return;
    }
    sesion.iniciarPortal(datos.idToken, usuario, arbol);
  } catch (e) {
    logPortal('Falló inicio/listarmenu', { error: e });
    sesion.errorPortal.set(mensajeError(e));
  }
}

/** Rutas (router) de todas las opciones de listarmenu, para el log cuando ninguna es una pantalla de Contratos. */
export function rutasDe(opciones: OpcionMenu[]): string[] {
  return opciones.flatMap(o => [o.router ?? '', ...rutasDe(o.submenu ?? [])]).filter(Boolean);
}
