import { Observable } from 'rxjs';
import { Usuario } from './models';

/**
 * Perfiles de Seguridad TPP que dan los roles de Contratos (los mismos de PerfilesContratos.java del back). Se crean en
 * el módulo de seguridad, se asignan a cada usuario y llegan en el idToken; el back los convierte en roles y es quien
 * valida cada acción. El front solo los usa para mostrar u ocultar opciones y para decir qué perfil pedir.
 */
export const PREFIJO_PERFIL = 'GRP_TPP_CONTRATOS_';

const NOMBRE_PERFIL: Readonly<Record<string, string>> = {
  ADMIN: 'ADMINISTRADOR', RESPONSABLE_CONTRACTUAL: 'RESPONSABLE', CONTRAPARTE_EXTERNA: 'CONTRAPARTE',
};

export const SIN_PERFILES = `No tiene perfiles de Contratos asignados en MyTPP: puede consultar sus menús, pero no ejecutar acciones. `
  + `Solicite a Seguridad TI el perfil que corresponda (${PREFIJO_PERFIL}…).`;

/** Perfil de Seguridad TPP que da un rol de Contratos: ABOGADO → GRP_TPP_CONTRATOS_ABOGADO. */
export function perfilDe(rol: string): string {
  return PREFIJO_PERFIL + (NOMBRE_PERFIL[rol] ?? rol);
}

/** Indicación para un mensaje de advertencia: qué perfil pedir a Seguridad TI. */
export function solicitarPerfil(...roles: string[]): string {
  return `Solicite a Seguridad TI el perfil ${[...new Set(roles.map(perfilDe))].join(' o ')} en MyTPP.`;
}

/** Aviso cuando el usuario de MyTPP no tiene ningún perfil de Contratos (el back no le dio roles). */
export function avisoSinPerfiles(usuario: Pick<Usuario, 'roles'> | null): string | null {
  return usuario && usuario.roles.length > 0 ? null : SIN_PERFILES;
}

/** Sesión a la que se le actualizan los roles (SesionService o un doble en pruebas). */
export interface SesionRoles { usuario(): Usuario | null; actualizar(u: Usuario): void; }

/**
 * Roles de Contratos del usuario de MyTPP: los calcula el back con sus perfiles de Seguridad TPP (auth/me). Se conservan
 * los perfiles y el nombre recibidos de MyTPP (cpcPersonaEmpresa: el del back puede ser el «-» de Cognito) y, si no tiene
 * ningún perfil de Contratos, se avisa qué pedir. Si falla, el menú sigue igual.
 */
export function cargarRolesPortal(me: Observable<Usuario>, sesion: SesionRoles, avisar: (texto: string) => void): void {
  const actual = sesion.usuario();
  me.subscribe({
    next: u => {
      sesion.actualizar({ ...u, perfiles: actual?.perfiles, nombre: actual?.nombre || u.nombre });
      const aviso = avisoSinPerfiles(u);
      if (aviso) avisar(aviso);
    },
    error: () => undefined,
  });
}
