> Equivale a: `/tpp:back-nuevo-copia <ruta-ms-origen> <Controller> <método,...> <puerto>`

# Back: microservicio nuevo copiando endpoints de otro

> Cómo usarlo: abre Claude Code en la carpeta del repo nuevo (vacío). Con el plugin instalado basta con el comando de
> arriba. Sin plugin, completa **Datos** y pega el bloque.

## Datos
- Microservicio origen: <COMPLETAR, p. ej. C:\Users\...\Documentario\tpp-ms-neg-documentacion-v.1.0.0>
- Controller: <COMPLETAR, p. ej. ConocimientoController>
- Métodos: <COMPLETAR, p. ej. listarVisor>
- Puerto: <COMPLETAR, p. ej. 6131>
- Nombre del nuevo ms: el de la carpeta destino

---

```text
Realiza copia de estructura del backend con ruta: <Microservicio origen>.
Luego copia solo los archivos referentes al controller <Controller> y de los métodos <Métodos>
(service, impl, mapper, request/response, DTOs y sus tests filtrados a esos métodos).
Renombra el proyecto con el nombre de la carpeta destino en rootProject.name, spring.application.name,
context-path y buildspec. El puerto de este backend es: <Puerto>.
Al final, verifica referencias y dependencias del proyecto con ./gradlew build. No hagas commit.
```
