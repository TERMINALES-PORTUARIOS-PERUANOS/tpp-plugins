// Pruebas unitarias con Vitest y cobertura LCOV para SonarQube.
// La canalizacion TPP ejecuta `npm test -- --watch=false --browsers=HeadlessChrome --code-coverage`
// (opciones de Karma). Vitest no las usa: se ignoran y siempre se corre una vez con cobertura.
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync } from 'node:fs';

const resultado = spawnSync('npx', ['ng', 'test', '--watch=false', '--coverage'], { stdio: 'inherit', shell: true });
const lcov = 'coverage/tpp-web-aplicaciones/lcov.info';
if (existsSync(lcov)) {
  // Sonar lee coverage/lcov.info
  copyFileSync(lcov, 'coverage/lcov.info');
}
process.exit(resultado.status ?? 1);
