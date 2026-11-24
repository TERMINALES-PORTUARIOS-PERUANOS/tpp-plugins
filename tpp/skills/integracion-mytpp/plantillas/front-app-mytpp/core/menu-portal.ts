import { MenuHijo, MenuPadre, OpcionMenu } from './models';

/** Pantalla de Contratos que puede abrir un menú registrado en MyTPP. */
export interface Pantalla { codigo: string; nombre: string; ruta: string; }

/**
 * Pantallas de Contratos. La ruta es la misma que debe grabarse en BD como ruta del menú (sin la barra inicial):
 * «contrato/bandeja», «contrato/contratos», «contrato/contratos/nuevo», etc. Inicio siempre está disponible.
 */
export const PANTALLAS: readonly Pantalla[] = [
  { codigo: 'bandeja', nombre: 'Mi bandeja', ruta: '/contrato/bandeja' },
  { codigo: 'contratos', nombre: 'Contratos', ruta: '/contrato/contratos' },
  { codigo: 'solicitud', nombre: 'Nueva solicitud', ruta: '/contrato/contratos/nuevo' },
  { codigo: 'obligaciones', nombre: 'Obligaciones', ruta: '/contrato/obligaciones' },
  { codigo: 'vencimientos', nombre: 'Vencimientos', ruta: '/contrato/vencimientos' },
  { codigo: 'terceros', nombre: 'Terceros', ruta: '/contrato/terceros' },
  { codigo: 'riesgos', nombre: 'Riesgos', ruta: '/contrato/riesgos' },
  { codigo: 'reportes', nombre: 'Reportes', ruta: '/contrato/reportes' },
  { codigo: 'auditoria', nombre: 'Auditoría', ruta: '/contrato/auditoria' },
  { codigo: 'configuracion', nombre: 'Configuración', ruta: '/contrato/configuracion' },
  { codigo: 'flujo', nombre: 'Flujo contractual', ruta: '/contrato/flujo' },
];

/** Sin tildes, sin espacios en los extremos y en minúsculas. */
export function normalizar(texto: string | null | undefined): string {
  return (texto ?? '').normalize('NFD').replaceAll(/\p{M}/gu, '').trim().toLowerCase();
}

/** Ruta registrada sin barras al inicio ni al final, con una barra delante: «contrato/bandeja/» → «/contrato/bandeja». */
function rutaLimpia(ruta: string | null | undefined): string {
  let r = normalizar(ruta);
  while (r.startsWith('/')) r = r.slice(1);
  while (r.endsWith('/')) r = r.slice(0, -1);
  return `/${r}`;
}

/** Pantalla de un menú hijo por su ruta (router de listarmenu = ruta grabada en BD). Si no coincide, no se muestra. */
export function pantallaDe(ruta: string | null | undefined): Pantalla | null {
  const r = rutaLimpia(ruta);
  return PANTALLAS.find(p => p.ruta === r) ?? null;
}

const orden = (o: OpcionMenu): number => o.cpnOrdenMenu ?? o.orden ?? 0;

function agregarHojas(opciones: OpcionMenu[], hijos: MenuHijo[]): void {
  for (const o of opciones) {
    if (o.submenu?.length) {
      agregarHojas(o.submenu, hijos);
      continue;
    }
    const pantalla = pantallaDe(o.router);
    if (pantalla && !hijos.some(h => h.codigo === pantalla.codigo)) {
      hijos.push({ nombre: o.descripcion ?? pantalla.nombre, orden: orden(o), ruta: pantalla.ruta, codigo: pantalla.codigo });
    }
  }
}

/**
 * Menú de Contratos con la respuesta de tpp-app-core inicio/listarmenu (la misma que arma el menú de MyTPP): padres de
 * nivel 1 con su submenu. Las hojas que no son pantallas de Contratos no se muestran, ni los padres sin hijos.
 */
export function arbolDe(opciones: OpcionMenu[] | null | undefined): MenuPadre[] {
  const padres: MenuPadre[] = [];
  for (const p of opciones ?? []) {
    const hijos: MenuHijo[] = [];
    agregarHojas(p.submenu ?? [], hijos);
    if (hijos.length) {
      padres.push({ nombre: p.descripcion ?? '', icono: p.cpcMenuIcono ?? '', orden: orden(p), hijos });
    }
  }
  return padres;
}

/** Códigos de pantalla permitidos (los usan las rutas de Contratos). */
export function codigos(arbol: MenuPadre[]): string[] {
  return [...new Set(arbol.flatMap(p => p.hijos.map(h => h.codigo)))];
}
