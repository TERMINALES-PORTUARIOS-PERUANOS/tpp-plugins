import { inicialesDe, nombreCorto } from './persona';

describe('nombreCorto (cpcPersonaEmpresa de MyTPP: APELLIDOS NOMBRES)', () => {
  it('toma el primer nombre y el apellido paterno', () => {
    expect(nombreCorto('ZARATE LA CRUZ CARLOS MANUEL')).toBe('Carlos Zarate');
    expect(nombreCorto('ZARATE LOPEZ CARLOS')).toBe('Carlos Zarate');
    expect(nombreCorto(' zarate   carlos ')).toBe('Carlos Zarate');
  });

  it('respeta los apellidos compuestos', () => {
    expect(nombreCorto('DE LA CRUZ PEREZ JUAN')).toBe('Juan de la Cruz');
    expect(nombreCorto('DE LA CRUZ JUAN')).toBe('Juan de la Cruz');
    expect(nombreCorto('ÑAUPARI DEL CASTILLO ÁNGEL')).toBe('Ángel Ñaupari');
  });

  it('una sola palabra o sin letras', () => {
    expect(nombreCorto('CARLOS')).toBe('Carlos');
    expect(nombreCorto('- -')).toBe('');
    expect(nombreCorto(null)).toBe('');
    expect(nombreCorto(undefined)).toBe('');
  });
});

describe('inicialesDe', () => {
  it('primera letra del nombre y del apellido', () => {
    expect(inicialesDe('Carlos Zarate')).toBe('CZ');
    expect(inicialesDe('Juan de la Cruz')).toBe('JC');
    expect(inicialesDe('czarate')).toBe('C');
    expect(inicialesDe('')).toBe('?');
    expect(inicialesDe(undefined)).toBe('?');
  });
});
