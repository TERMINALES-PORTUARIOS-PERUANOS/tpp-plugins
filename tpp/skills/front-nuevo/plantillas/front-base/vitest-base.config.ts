import { defineConfig } from 'vitest/config';

// Base de Vitest para ng test: el primer render de PrimeNG puede tardar en CodeBuild
export default defineConfig({
  test: {
    testTimeout: 20000,
    coverage: {
      thresholds: {
        perFile: true,
        lines: 90,
      },
    },
  },
});
