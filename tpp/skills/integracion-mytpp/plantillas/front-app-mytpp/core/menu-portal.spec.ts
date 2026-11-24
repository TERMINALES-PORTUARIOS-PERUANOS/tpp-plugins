import { arbolDe, codigos, normalizar, pantallaDe } from './menu-portal';
import { OpcionMenu } from './models';

/** Respuesta de tpp-app-core inicio/listarmenu para «Contrato IA» (como la recibe MyTPP). */
const listarMenu: OpcionMenu[] = [
  {
    id: 1, descripcion: 'Gestión de Contratos', cpcMenuIcono: 'contratos', nivel: 1, cpnOrdenMenu: 2, submenu: [
      { id: 3, descripcion: 'Mi bandeja', router: 'contrato/bandeja', cpnOrdenMenu: 1, submenu: [] },
      { id: 2, descripcion: 'Contratos', router: 'contrato/contratos', cpnOrdenMenu: 2, submenu: [] },
      // Mismo nombre que una pantalla pero otra ruta: no se muestra
      { id: 11, descripcion: 'Nueva solicitud', router: 'contratoia/nueva-solicitud', cpnOrdenMenu: 5 },
      { id: 4, descripcion: 'Pantalla ajena', router: 'otra/pantalla', cpnOrdenMenu: 3 },
      {
        id: 5, descripcion: 'Más', router: '', cpnOrdenMenu: 4, submenu: [
          { id: 6, descripcion: 'Riesgos del contrato', router: '/contrato/riesgos/', orden: 7 },
          { id: 7, descripcion: 'Contratos (repetido)', router: 'Contrato/Contratos/' },
        ],
      },
    ],
  },
  { id: 8, descripcion: 'Sin pantallas', nivel: 1, submenu: [{ id: 9, descripcion: 'Otra cosa', router: 'x' }] },
  { id: 10, descripcion: 'Vacío', nivel: 1 },
];

describe('menú de MyTPP en Contratos', () => {
  it('arma padres e hijos con la respuesta de listarmenu', () => {
    const arbol = arbolDe(listarMenu);
    expect(arbol).toEqual([
      {
        nombre: 'Gestión de Contratos', icono: 'contratos', orden: 2, hijos: [
          { nombre: 'Mi bandeja', orden: 1, ruta: '/contrato/bandeja', codigo: 'bandeja' },
          { nombre: 'Contratos', orden: 2, ruta: '/contrato/contratos', codigo: 'contratos' },
          { nombre: 'Riesgos del contrato', orden: 7, ruta: '/contrato/riesgos', codigo: 'riesgos' },
        ],
      },
    ]);
    expect(codigos(arbol)).toEqual(['bandeja', 'contratos', 'riesgos']);
  });

  it('usa valores por defecto si faltan datos', () => {
    const arbol = arbolDe([{ submenu: [{ router: 'contrato/flujo' }] }]);
    expect(arbol).toEqual([{ nombre: '', icono: '', orden: 0, hijos: [{ nombre: 'Flujo contractual', orden: 0, ruta: '/contrato/flujo', codigo: 'flujo' }] }]);
    expect(arbolDe(null)).toEqual([]);
    expect(arbolDe(undefined)).toEqual([]);
    expect(codigos([])).toEqual([]);
  });

  it('reconoce la pantalla solo por la ruta grabada en BD (sin barras extremas, tildes ni mayúsculas)', () => {
    expect(pantallaDe('contrato/bandeja')?.codigo).toBe('bandeja');
    expect(pantallaDe('contrato/contratos')?.codigo).toBe('contratos');
    expect(pantallaDe('/Contrato/Contratos/Nuevo/')?.codigo).toBe('solicitud');
    expect(pantallaDe('contrato/configuración')?.codigo).toBe('configuracion');
    expect(pantallaDe('bandeja')).toBeNull();
    expect(pantallaDe('contratoia/contrato')).toBeNull();
    expect(pantallaDe(null)).toBeNull();
    expect(normalizar(null)).toBe('');
    expect(normalizar(' Gestión ')).toBe('gestion');
  });
});
