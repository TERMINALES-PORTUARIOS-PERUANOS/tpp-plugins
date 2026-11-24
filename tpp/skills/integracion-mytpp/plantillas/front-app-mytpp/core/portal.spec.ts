import { HttpErrorResponse } from '@angular/common/http';
import { EnvironmentInjector, runInInjectionContext } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';
import { Api } from './api';
import { OpcionMenu } from './models';
import { SESION_VENCIDA, SIN_MENUS, SIN_SOLUCION, VentanaPortal, iniciarDesdePortal, leerDatosPortal, perfilesDe, rutasDe, usuarioDe } from './portal';
import { SesionService } from './sesion';

function ventana(href: string) {
  const v = {
    location: { href },
    history: { state: { a: 1 }, replaceState: vi.fn((_e: unknown, _t: string, url: string) => { v.location.href = url; }) },
  };
  return v satisfies VentanaPortal;
}

/** idToken sin firma (la firma la valida el backend en cada opción). */
function idToken(claims: Record<string, unknown>): string {
  const b64 = (o: unknown) => btoa(unescape(encodeURIComponent(JSON.stringify(o)))).replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');
  return `${b64({ alg: 'RS256' })}.${b64(claims)}.firma`;
}
const enUnaHora = () => Math.floor(Date.now() / 1000) + 3600;
const tok = idToken({ 'cognito:username': 'CZarate', name: 'Carlos', family_name: 'Zárate', email: 'c@tpp.pe', exp: enUnaHora() });
const menu: OpcionMenu[] = [{ descripcion: 'Gestión de Contratos', submenu: [{ descripcion: 'Mi bandeja', router: 'contrato/bandeja' }] }];

describe('leerDatosPortal', () => {
  it('lee el idToken, los perfiles y la solución del fragmento y los borra de la dirección', () => {
    const v = ventana('http://localhost:4302/#idToken=aaa&cpcPerfiles=%5B%22A%22%5D&cpnIDUsuario=5&cpnID_Solucion=18');
    expect(leerDatosPortal(v)).toEqual({ idToken: 'aaa', cpcPerfiles: '["A"]', cpnIdSolucion: 18, cpcPersonaEmpresa: null });
    expect(v.location.href).toBe('http://localhost:4302/');
    expect(v.history.replaceState).toHaveBeenCalledWith({ a: 1 }, '', 'http://localhost:4302/');
  });

  it('acepta la sesión después de una ruta con # o en la consulta y conserva lo demás', () => {
    const v = ventana('http://app/#/bandeja?x=1&idToken=bbb');
    expect(leerDatosPortal(v)).toEqual({ idToken: 'bbb', cpcPerfiles: null, cpnIdSolucion: null, cpcPersonaEmpresa: null });
    expect(v.location.href).toBe('http://app/#/bandeja?x=1');
    const q = ventana('http://app/?idToken=ccc&cpnID_Solucion=0#/inicio');
    expect(leerDatosPortal(q)).toEqual({ idToken: 'ccc', cpcPerfiles: null, cpnIdSolucion: null, cpcPersonaEmpresa: null });
    expect(q.location.href).toBe('http://app/#/inicio');
  });

  it('sin datos de MyTPP no toca la dirección; sin idToken no hay sesión', () => {
    const v = ventana('http://app/#/inicio');
    expect(leerDatosPortal(v)).toBeNull();
    expect(v.history.replaceState).not.toHaveBeenCalled();
    expect(leerDatosPortal(ventana('http://app/#cpcPerfiles=x'))).toBeNull();
  });
});

describe('datos del usuario de MyTPP', () => {
  it('lee los perfiles como JSON o lista con comas', () => {
    expect(perfilesDe('["GRP_A","GRP_B"]')).toEqual(['GRP_A', 'GRP_B']);
    expect(perfilesDe(' GRP_A , GRP_B ,')).toEqual(['GRP_A', 'GRP_B']);
    expect(perfilesDe('{"a":1}')).toEqual(['{"a":1}']);
    expect(perfilesDe(null)).toEqual([]);
  });

  it('arma el usuario con el idToken', () => {
    expect(usuarioDe(tok, ['GRP_TPP_Administradores'])).toEqual({
      id: '', username: 'czarate', nombre: 'Carlos Zárate', email: 'c@tpp.pe', origen: 'PORTAL', roles: [],
      perfiles: ['GRP_TPP_Administradores'], activo: true, mfaActivo: false, bloqueado: false,
    });
    expect(usuarioDe(idToken({ sub: 'uuid-1' }), [])?.nombre).toBe('uuid-1');
    expect(usuarioDe(idToken({ sub: 'uuid-1' }), [])?.email).toBeUndefined();
    expect(usuarioDe(idToken({}), [])).toBeNull();
    expect(usuarioDe('no-es-jwt', [])).toBeNull();
  });

  it('usa el nombre de la persona que envía MyTPP; si no llegó, el del token con letras o el usuario', () => {
    expect(usuarioDe(tok, [], 'ZARATE LA CRUZ CARLOS MANUEL')?.nombre).toBe('Carlos Zarate');
    const sinNombre = idToken({ 'cognito:username': 'CZarate', name: '-', family_name: '-' });
    expect(usuarioDe(sinNombre, [])?.nombre).toBe('czarate');
    expect(usuarioDe(sinNombre, [], '  ')?.nombre).toBe('czarate');
    expect(usuarioDe(idToken({ 'cognito:username': 'x', given_name: 'ANA', name: 'Ana María', family_name: 'PÉREZ' }), [])?.nombre).toBe('Ana Pérez');
  });
});

describe('iniciarDesdePortal (sin backend de Contratos)', () => {
  const sesion = { iniciarPortal: vi.fn(), errorPortal: { set: vi.fn() } };
  let api: { listarMenu: ReturnType<typeof vi.fn> };

  beforeEach(() => {
    vi.clearAllMocks();
    api = { listarMenu: vi.fn(() => of(menu)) };
    TestBed.configureTestingModule({ providers: [{ provide: Api, useValue: api }, { provide: SesionService, useValue: sesion }] });
  });

  const correr = (href: string) => runInInjectionContext(TestBed.inject(EnvironmentInjector), () => iniciarDesdePortal(ventana(href)));

  it('abre la sesión con el idToken y pide el menú a tpp-app-core igual que MyTPP', async () => {
    await correr(`http://app/#idToken=${tok}&cpcPerfiles=%5B%22GRP_TPP_Administradores%22%5D&cpnID_Solucion=18&cpcPersonaEmpresa=ZARATE%20LA%20CRUZ%20CARLOS%20MANUEL`);
    expect(api.listarMenu).toHaveBeenCalledWith(18, 'czarate', tok);
    expect(sesion.iniciarPortal).toHaveBeenCalledWith(tok, expect.objectContaining({ username: 'czarate', nombre: 'Carlos Zarate', perfiles: ['GRP_TPP_Administradores'] }), [
      { nombre: 'Gestión de Contratos', icono: '', orden: 0, hijos: [{ nombre: 'Mi bandeja', orden: 0, ruta: '/contrato/bandeja', codigo: 'bandeja' }] },
    ]);
  });

  it('sin datos de MyTPP no hace nada', async () => {
    await correr('http://app/#/inicio');
    expect(api.listarMenu).not.toHaveBeenCalled();
    expect(sesion.errorPortal.set).not.toHaveBeenCalled();
  });

  it('con el idToken vencido o ilegible vuelve a pedir ingresar en MyTPP', async () => {
    await correr(`http://app/#idToken=${idToken({ 'cognito:username': 'x', exp: 1 })}&cpnID_Solucion=18`);
    await correr(`http://app/#idToken=${idToken({ 'cognito:username': 'x' })}&cpnID_Solucion=18`);
    await correr('http://app/#idToken=basura&cpnID_Solucion=18');
    expect(sesion.errorPortal.set).toHaveBeenNthCalledWith(1, SESION_VENCIDA);
    expect(sesion.errorPortal.set).toHaveBeenNthCalledWith(2, SESION_VENCIDA);
    expect(sesion.errorPortal.set).toHaveBeenNthCalledWith(3, SESION_VENCIDA);
    expect(api.listarMenu).not.toHaveBeenCalled();
  });

  it('sin solución pide abrir desde Lista Aplicaciones', async () => {
    await correr(`http://app/#idToken=${tok}`);
    expect(sesion.errorPortal.set).toHaveBeenCalledWith(SIN_SOLUCION);
    expect(api.listarMenu).not.toHaveBeenCalled();
  });

  it('sin menús de Contratos no abre la sesión', async () => {
    api.listarMenu.mockReturnValue(of([]));
    await correr(`http://app/#idToken=${tok}&cpnID_Solucion=18`);
    expect(sesion.errorPortal.set).toHaveBeenCalledWith(SIN_MENUS);
    expect(sesion.iniciarPortal).not.toHaveBeenCalled();
  });

  it('si tpp-app-core falla muestra su mensaje', async () => {
    api.listarMenu.mockReturnValue(throwError(() => new HttpErrorResponse({ status: 0 })));
    await correr(`http://app/#idToken=${tok}&cpnID_Solucion=18`);
    expect(sesion.errorPortal.set).toHaveBeenCalledWith('No hay conexión con el servidor. Verifique su red e intente nuevamente.');
  });

  describe('logs de diagnóstico (consola, fuera de producción)', () => {
    let info: { mock: { calls: unknown[][] }; mockRestore(): void };
    const mensajes = (): string[] => info.mock.calls.map((c: unknown[]) => String(c[0]));

    beforeEach(() => { info = vi.spyOn(globalThis.console, 'info').mockImplementation(() => undefined); });
    afterEach(() => info.mockRestore());

    it('registra lo recibido, la llamada a listarmenu y su respuesta, sin el idToken completo', async () => {
      await correr(`http://app/#idToken=${tok}&cpnID_Solucion=18`);
      expect(info).toHaveBeenCalledWith('[Contratos ← MyTPP] Datos recibidos de MyTPP', expect.objectContaining({
        cpnID_Solucion: 18, usuario: 'czarate', idToken: expect.stringContaining('caracteres'),
      }));
      expect(info).toHaveBeenCalledWith('[Contratos ← MyTPP] GET inicio/listarmenu', expect.objectContaining({
        url: expect.stringMatching(/\/inicio\/listarmenu$/), cpnIdSolucion: 18, cpMiembro: 'czarate',
      }));
      expect(info).toHaveBeenCalledWith('[Contratos ← MyTPP] Respuesta de inicio/listarmenu', expect.objectContaining({ opciones: menu }));
      expect(JSON.stringify(info.mock.calls)).not.toContain(tok);
    });

    it('explica por qué no hay menús: respuesta vacía o rutas que no son de Contratos', async () => {
      api.listarMenu.mockReturnValue(of(null));
      await correr(`http://app/#idToken=${tok}&cpnID_Solucion=18`);
      expect(mensajes().some(m => m.includes('cpnNivelMenu = 1'))).toBe(true);

      api.listarMenu.mockReturnValue(of([{ descripcion: 'Otro', submenu: [{ descripcion: 'X', router: 'otra/app' }] }]));
      await correr(`http://app/#idToken=${tok}&cpnID_Solucion=18`);
      expect(info).toHaveBeenCalledWith(expect.stringContaining('ninguna ruta coincide'), { rutas: ['otra/app'] });
      expect(sesion.errorPortal.set).toHaveBeenCalledWith(SIN_MENUS);
    });

    it('registra cuando no llegan datos, falta la solución, el token venció o falla la llamada', async () => {
      await correr('http://app/#/inicio');
      await correr(`http://app/#idToken=${tok}`);
      await correr('http://app/#idToken=basura&cpnID_Solucion=18');
      api.listarMenu.mockReturnValue(throwError(() => new HttpErrorResponse({ status: 500 })));
      await correr(`http://app/#idToken=${tok}&cpnID_Solucion=18`);
      const texto = mensajes().join(' | ');
      expect(texto).toContain('No llegó idToken');
      expect(texto).toContain('No llegó cpnID_Solucion');
      expect(texto).toContain('idToken sin usuario o vencido');
      expect(texto).toContain('Falló inicio/listarmenu');
      expect(info).toHaveBeenCalledWith(expect.stringContaining('Datos recibidos'), expect.objectContaining({ usuario: null, expira: null }));
    });
  });

  it('rutasDe junta las rutas de todos los niveles', () => {
    expect(rutasDe([{ router: 'a', submenu: [{ router: 'b', submenu: [{ descripcion: 'sin ruta' }] }] }])).toEqual(['a', 'b']);
  });
});
