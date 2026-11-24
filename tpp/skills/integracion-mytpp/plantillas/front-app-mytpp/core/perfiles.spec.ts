import { of, throwError } from 'rxjs';
import { Usuario } from './models';
import { PREFIJO_PERFIL, SIN_PERFILES, SesionRoles, avisoSinPerfiles, cargarRolesPortal, perfilDe, solicitarPerfil } from './perfiles';

const usuario = (roles: string[], perfiles?: string[]): Usuario => ({
  id: '1', username: 'czarate', nombre: 'Carlos Zarate', origen: 'PORTAL', roles, perfiles,
  activo: true, mfaActivo: false, bloqueado: false,
});

function sesion(actual: Usuario | null) {
  const doble = { usuario: () => actual, actualizar: vi.fn<(u: Usuario) => void>() };
  return doble satisfies SesionRoles;
}

describe('perfiles de Seguridad TPP', () => {
  it('cada rol tiene su perfil, con los mismos nombres que el back', () => {
    expect(perfilDe('ABOGADO')).toBe('GRP_TPP_CONTRATOS_ABOGADO');
    expect(perfilDe('ADMIN')).toBe('GRP_TPP_CONTRATOS_ADMINISTRADOR');
    expect(perfilDe('RESPONSABLE_CONTRACTUAL')).toBe('GRP_TPP_CONTRATOS_RESPONSABLE');
    expect(perfilDe('CONTRAPARTE_EXTERNA')).toBe('GRP_TPP_CONTRATOS_CONTRAPARTE');
  });

  it('indica qué perfil pedir, sin repetirlos', () => {
    expect(solicitarPerfil('ABOGADO', 'AUDITOR', 'ABOGADO'))
      .toBe('Solicite a Seguridad TI el perfil GRP_TPP_CONTRATOS_ABOGADO o GRP_TPP_CONTRATOS_AUDITOR en MyTPP.');
  });

  it('avisa solo cuando el usuario no tiene roles de Contratos', () => {
    expect(avisoSinPerfiles({ roles: ['SOLICITANTE'] })).toBeNull();
    expect(avisoSinPerfiles({ roles: [] })).toBe(SIN_PERFILES);
    expect(avisoSinPerfiles(null)).toBe(SIN_PERFILES);
    expect(SIN_PERFILES).toContain(PREFIJO_PERFIL);
  });

  it('actualiza los roles que da el back y conserva los perfiles recibidos de MyTPP', () => {
    const s = sesion(usuario([], ['GRP_TPP_CONTRATOS_ABOGADO']));
    const avisar = vi.fn();
    cargarRolesPortal(of({ ...usuario(['ABOGADO']), nombre: '- -' }), s, avisar);
    expect(s.actualizar).toHaveBeenCalledWith(expect.objectContaining({
      roles: ['ABOGADO'], perfiles: ['GRP_TPP_CONTRATOS_ABOGADO'], nombre: 'Carlos Zarate',
    }));
    expect(avisar).not.toHaveBeenCalled();
  });

  it('avisa qué pedir si no tiene perfiles de Contratos, y no hace nada si el back falla', () => {
    const s = sesion(null);
    const avisar = vi.fn();
    cargarRolesPortal(of(usuario([])), s, avisar);
    expect(avisar).toHaveBeenCalledWith(SIN_PERFILES);
    expect(s.actualizar).toHaveBeenCalledWith(expect.objectContaining({ nombre: 'Carlos Zarate', perfiles: undefined }));
    cargarRolesPortal(throwError(() => new Error('sin red')), s, avisar);
    expect(s.actualizar).toHaveBeenCalledTimes(1);
    expect(avisar).toHaveBeenCalledTimes(1);
  });
});
