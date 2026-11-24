import { environment } from '../../environments/environment';

/** Consola donde se escribe el log (globalThis.console o un doble en pruebas). */
export interface ConsolaPortal { info(...datos: unknown[]): void; }

const PREFIJO = '[Contratos ← MyTPP]';

/**
 * Log de diagnóstico del ingreso desde MyTPP (qué llegó en la dirección, qué se pidió a tpp-app-core y qué respondió).
 * Solo fuera de producción: en la consola del navegador, filtrar por «Contratos ← MyTPP».
 */
export function logPortal(mensaje: string, datos: Record<string, unknown> = {}, consola: ConsolaPortal = globalThis.console,
  activo = !environment.produccion): void {
  if (activo) consola.info(`${PREFIJO} ${mensaje}`, datos);
}

/** El idToken nunca va completo al log: solo inicio, fin y largo para reconocerlo. */
export function tokenOculto(token: string): string {
  return token.length > 12 ? `${token.slice(0, 6)}…${token.slice(-4)} (${token.length} caracteres)` : '***';
}
