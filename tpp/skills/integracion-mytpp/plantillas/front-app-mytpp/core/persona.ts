/** Partículas de apellidos compuestos: «DE LA CRUZ», «DEL CASTILLO», «SAN MARTIN»… */
const PARTICULAS = new Set(['de', 'del', 'la', 'las', 'los', 'y', 'san', 'santa', 'da', 'do', 'dos', 'van', 'von']);

/** Primera letra en mayúscula; las partículas en minúscula: «ZARATE LA CRUZ» → «Zarate la Cruz». */
function titulo(palabras: string[]): string {
  return palabras
    .map((p, i) => {
      const min = p.toLocaleLowerCase('es');
      return i > 0 && PARTICULAS.has(min) ? min : min.charAt(0).toLocaleUpperCase('es') + min.slice(1);
    })
    .join(' ');
}

/** Toma un apellido desde la posición i (con sus partículas), dejando al menos una palabra para los nombres. */
function apellido(palabras: string[], i: number): { texto: string[]; siguiente: number } {
  let j = i;
  while (j < palabras.length - 2 && PARTICULAS.has(palabras[j].toLocaleLowerCase('es'))) j++;
  return { texto: palabras.slice(i, j + 1), siguiente: j + 1 };
}

/**
 * Nombre corto de la persona («Carlos Zarate») a partir de cpcPersonaEmpresa de MyTPP, que viene como
 * «APELLIDO_PATERNO APELLIDO_MATERNO NOMBRES» (p. ej. «ZARATE LA CRUZ CARLOS MANUEL»). Con él se arman el saludo
 * (primer nombre) y las iniciales (nombre y apellido). '' si no hay un nombre con letras.
 */
export function nombreCorto(texto: string | null | undefined): string {
  const palabras = (texto ?? '').trim().split(/\s+/).filter(p => /\p{L}/u.test(p));
  if (palabras.length < 2) return titulo(palabras);
  const paterno = apellido(palabras, 0);
  const materno = paterno.siguiente < palabras.length - 1 ? apellido(palabras, paterno.siguiente) : paterno;
  const nombres = palabras.slice(materno.siguiente);
  return titulo([nombres[0], ...paterno.texto]);
}

/** Iniciales del nombre y del apellido para el círculo del usuario: «Carlos Zarate» → CZ, «Juan de la Cruz» → JC. */
export function inicialesDe(nombre: string | null | undefined): string {
  const palabras = (nombre ?? '').split(' ').filter(Boolean);
  const extremos = palabras.length > 1 ? [palabras[0], ...palabras.slice(-1)] : palabras;
  return extremos.map(p => p.charAt(0)).join('').toUpperCase() || '?';
}
