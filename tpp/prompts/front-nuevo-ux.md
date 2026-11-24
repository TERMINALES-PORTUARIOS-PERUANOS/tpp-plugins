> Equivale a: `/tpp:front-nuevo-ux <ruta-módulo-ux> <ruta new-core> <puerto> [ruta-base]`

# Front: microfrontend nuevo desde un módulo de UX

> Cómo usarlo: abre Claude Code en la carpeta del repo nuevo (vacío). Con el plugin instalado basta con el comando de
> arriba. Sin plugin, completa **Datos** y pega el bloque.

## Datos
- Módulo UX: <COMPLETAR, p. ej. C:\Users\...\UX\tpp-web-base-ux\src\app\modules\seguimiento-importacion>
- Ruta new-core: <COMPLETAR, p. ej. new-core/documentacion/seguimiento-importacion>
- Puerto: <COMPLETAR, p. ej. 4412>
- Base: <C:\Users\...\Maestras\tpp-web-persona>
- Nombre del proyecto: carpeta del repo con `_` → `-` (p. ej. tpp-web-documentacion-seguimiento-importacion)

---

```text
Crea un microfrontend Angular en este repo a partir de dos fuentes:

1. BASE: copia la estructura de <Base>
   (config, core, shared, environments, modules/error-pages), sin sus módulos funcionales
   ni node_modules/dist/coverage/.angular.
   Renombra el proyecto a <Nombre del proyecto> en todos los archivos.
   El baseHref de angular.json es /b2s/<carpeta exacta del repo>/browser/.

2. MÓDULO: toma <Módulo UX>
   y aplánalo en src/app (es un microfrontend, NO va dentro de modules/):
   - views/*        → src/app/views/
   - components/*   → src/app/components/  (sin subcarpeta del módulo)
   - core/models/*  → src/app/core/models/
   - core/utils/*   → src/app/core/utils/
   - No copies el *.routes.ts del módulo: define sus rutas directamente en app.routes.ts.

3. RUTEO: monta las vistas bajo <Ruta new-core>
   (p. ej. visor, detalles/:id; vacío → visor), protegido con AuthGuard; la raíz redirige ahí.
   Actualiza los routerLink/navigate absolutos a la nueva ruta.

4. PUERTO: <Puerto> (script start y serve.options.port en angular.json).

5. DEPENDENCIAS: trae de tpp-web-base-ux los componentes/pipes/modelos de shared y core
   que el módulo use (incluidas las dependencias transitivas). Si ya existen en la base
   y son distintos, usa la versión de UX. Agrega a package.json los paquetes que falten.

6. VERIFICACIÓN: npm ci, ng build (local y producción) y ng test en headless;
   adapta los specs heredados a la nueva ruta. No hagas commit.
```
