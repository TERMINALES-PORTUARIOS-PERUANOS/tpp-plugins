> Equivale a: `/tpp:menu-nuevo-front <ruta new-core> <idMenu> <puerto-local> [ruta-portal]`

# Portal: menú nuevo para un microfrontend

> Cómo usarlo: abre Claude Code en el repo del portal (`tpp-web-core`). Con el plugin instalado basta con el comando
> de arriba. Sin plugin, completa **Datos** y pega el bloque.

## Datos
- Ruta new-core: <COMPLETAR, p. ej. new-core/documentacion/seguimiento-embarque>
- Página de referencia: <p. ej. new-core/documentacion/reportes>
- idMenu: <COMPLETAR, p. ej. 10500>
- Puerto local del microfrontend: <COMPLETAR, p. ej. 4411>
- Repo del front: <p. ej. tpp-web-documentacion-seguimiento_embarque>

---

```text
Adiciona un nuevo menú (page) con esta estructura: <Ruta new-core>, similar al de <Página de referencia>.
Usa como parámetro de la ruta el idMenu: <idMenu>.
Para el environment local: bts_<área>_<página con _>: 'http://localhost:<Puerto>/#/'.
Para los environments de dev, qa, preprd y prod usa el nombre del front: <Repo del front>.
Registra la ruta con MenuGuard y el componente en index.ts; crea los specs como los de la referencia.
Verifica con los tests y ng build. No hagas commit.
Recuerda que el idMenu se registra manualmente en el sistema de seguridad.
```
