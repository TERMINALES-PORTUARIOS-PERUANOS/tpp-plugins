import { definePreset } from '@primeuix/themes';
import Aura from '@primeuix/themes/aura';

/**
 * Tema PrimeNG con la guia de estilos TPP: primario naranja #FF6C37 y neutros de la marca.
 * Textos: principal neutral 800, apoyo neutral 500. Bordes neutral 100. Fondo neutral 50.
 */
const primario = {
  50: '#FFF1EB',
  100: '#FFE2D7',
  200: '#FFC4AF',
  300: '#FFA787',
  400: '#FF895F',
  500: '#FF6C37',
  600: '#CC562C',
  700: '#994121',
  800: '#662B16',
  900: '#33160B',
  950: '#1A0B06',
};

const neutral = {
  0: '#FFFFFF',
  50: '#F7F7F8',
  100: '#EFF0F1',
  200: '#DEE0E2',
  300: '#BDC2C6',
  400: '#9DA3A9',
  500: '#7C858D',
  600: '#5B6670',
  700: '#49525A',
  800: '#373D43',
  900: '#24292D',
  950: '#121416',
};

export const TemaTpp = definePreset(Aura, {
  primitive: {
    borderRadius: { none: '0', xs: '4px', sm: '4px', md: '8px', lg: '8px', xl: '12px' },
  },
  semantic: {
    primary: primario,
    colorScheme: {
      light: {
        surface: neutral,
        primary: {
          color: '{primary.500}',
          contrastColor: '#FFFFFF',
          hoverColor: '{primary.600}',
          activeColor: '{primary.700}',
        },
        text: {
          color: '{surface.900}',
          hoverColor: '{surface.950}',
          mutedColor: '{surface.600}',
          hoverMutedColor: '{surface.700}',
        },
        highlight: {
          background: '{primary.50}',
          focusBackground: '{primary.100}',
          color: '{primary.700}',
          focusColor: '{primary.800}',
        },
      },
    },
  },
});
