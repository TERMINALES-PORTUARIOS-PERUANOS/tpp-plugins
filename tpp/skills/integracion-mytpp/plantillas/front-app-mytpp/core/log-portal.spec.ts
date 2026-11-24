import { logPortal, tokenOculto } from './log-portal';

describe('logPortal', () => {
  it('escribe con prefijo solo si está activo (fuera de producción)', () => {
    const consola = { info: vi.fn() };
    logPortal('GET inicio/listarmenu', { cpnIdSolucion: 18 }, consola, true);
    logPortal('Sin datos', undefined, consola, true);
    logPortal('No se ve', {}, consola, false);
    expect(consola.info.mock.calls).toEqual([
      ['[Contratos ← MyTPP] GET inicio/listarmenu', { cpnIdSolucion: 18 }],
      ['[Contratos ← MyTPP] Sin datos', {}],
    ]);
  });

  it('por defecto usa la consola del navegador', () => {
    const info = vi.spyOn(globalThis.console, 'info').mockImplementation(() => undefined);
    logPortal('Hola');
    expect(info).toHaveBeenCalledWith('[Contratos ← MyTPP] Hola', {});
    info.mockRestore();
  });

  it('nunca muestra el idToken completo', () => {
    expect(tokenOculto('eyJhbGciOiJSUzI1NiJ9.abc.firma')).toBe('eyJhbG…irma (30 caracteres)');
    expect(tokenOculto('corto')).toBe('***');
  });
});
