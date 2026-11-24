import { TestBed } from '@angular/core/testing';
import { DomSanitizer } from '@angular/platform-browser';
import { environment } from '@env/environment';
import { MytppUrlService } from './mytpp-url.service';

describe('MytppUrlService', () => {
  let service: MytppUrlService;
  let sanitizer: jasmine.SpyObj<DomSanitizer>;
  const base = (environment as any).mytpp_auditoria;

  beforeEach(() => {
    sanitizer = jasmine.createSpyObj('DomSanitizer', ['bypassSecurityTrustResourceUrl']);
    sanitizer.bypassSecurityTrustResourceUrl.and.callFake((u: string) => u as any);
    TestBed.configureTestingModule({
      providers: [{ provide: DomSanitizer, useValue: sanitizer }],
    });
    service = TestBed.inject(MytppUrlService);
    spyOn(console, 'warn');
    spyOn(console, 'error');
  });

  afterEach(() => localStorage.clear());

  it('devuelve url vacia si falta el idToken', () => {
    localStorage.clear();
    const r = service.getSecureUrl('mytpp_auditoria', 'mytpp/auditoria');
    expect(r as any).toBe('');
    expect(console.warn).toHaveBeenCalled();
    expect(sanitizer.bypassSecurityTrustResourceUrl).toHaveBeenCalledWith('');
  });

  it('arma la url con idToken y parametros extra', () => {
    localStorage.setItem('idToken', 'tok');
    const r = service.getSecureUrl('mytpp_auditoria', 'mytpp/auditoria', { a: '1' }) as any as string;
    expect(r.startsWith(`${base}mytpp/auditoria?`)).toBeTrue();
    expect(r).toContain('idToken=tok');
    expect(r).toContain('a=1');
  });

  it('arma la url sin parametros extra', () => {
    localStorage.setItem('idToken', 'tok');
    const r = service.getSecureUrl('mytpp_auditoria', 'mytpp/auditoria') as any as string;
    expect(r).toBe(`${base}mytpp/auditoria?idToken=tok`);
  });

  it('envia tambien perfiles, id, tipo de usuario y nombre de la persona del portal', () => {
    localStorage.setItem('idToken', 'tok');
    localStorage.setItem('cpcPersonaEmpresa', 'ZARATE LA CRUZ CARLOS MANUEL');
    localStorage.setItem('cpcPerfiles', '["GRP_TPP_Administradores","GRP_TPP_PORTAL_FINANZAS"]');
    localStorage.setItem('cpnIDUsuario', '103028');
    localStorage.setItem('cpnUsuarioExterno', '0');
    const r = service.getSecureUrl('mytpp_auditoria', 'mytpp/auditoria') as any as string;
    const params = new URLSearchParams(r.split('?')[1]);
    expect(params.get('idToken')).toBe('tok');
    expect(JSON.parse(params.get('cpcPerfiles') as string)).toEqual(['GRP_TPP_Administradores', 'GRP_TPP_PORTAL_FINANZAS']);
    expect(params.get('cpnIDUsuario')).toBe('103028');
    expect(params.get('cpnUsuarioExterno')).toBe('0');
    expect(params.get('cpcPersonaEmpresa')).toBe('ZARATE LA CRUZ CARLOS MANUEL');
  });

  it('devuelve url vacia si la clave de environment no existe (origen no permitido)', () => {
    localStorage.setItem('idToken', 'tok');
    const r = service.getSecureUrl('mytpp_no_existe', 'mytpp/x');
    expect(r as any).toBe('');
    expect(console.warn).toHaveBeenCalled();
  });

  it('maneja errores de localStorage', () => {
    spyOn(Storage.prototype, 'getItem').and.throwError('boom');
    const r = service.getSecureUrl('mytpp_auditoria', 'mytpp/auditoria');
    expect(r as any).toBe('');
    expect(console.error).toHaveBeenCalled();
  });
});
