---
name: postman
description: Genera la colección Postman (v2.1) y el ENDPOINTS.md de un microservicio TPP a partir de su código: cada endpoint con descripción, ejemplo de request y response, la BD y el SP o SQL que ejecuta y qué parámetros le envía, variables de entorno ({{baseUrl}}, {{idToken}}, {{apiKey}}) y autenticación Bearer o API Key. Úsala cuando pidan una colección de Postman, documentar endpoints, saber qué SP usa un endpoint o probar un endpoint desde Postman.
---

# Colección Postman de un microservicio TPP

## Salida (en la carpeta `postman/` del repo)

1. `<repo>.postman_collection.json` (formato v2.1).
2. `ENDPOINTS.md`: una tabla por recurso, `Método | Endpoint | Qué hace | SP / SQL`, con la BD y el context path
   arriba (ejemplo real: `tpp-ms-sop-gestion_seguridad-v.1.0.0/postman/ENDPOINTS.md`).

## Cómo generarla (barato y sin inventar)

1. Recorrer **todos** los `@RestController`: `@RequestMapping` de la clase + `@GetMapping`/`@PostMapping` de cada
   método, `@PathVariable`, `@RequestParam` y el tipo del `@RequestBody`.
2. Para cada método, seguir controller → service impl → mapper (`@Select("EXEC sp …")`) o repository para saber el SP
   o la consulta y qué parámetros recibe. Si el SP no se ve en el código, decirlo; no suponerlo.
3. Armar el body de ejemplo con los campos reales del DTO de request (tipos y nombres exactos, p. ej.
   `cpnID_Solucion`). La respuesta de ejemplo con el DTO de response y el wrapper real (`Resultado<T>` con
   `codigo/mensaje/datos` o `ApiResponse<T>`).
4. Generarla con un script (Python o Node) que recorra el código y escriba el JSON: no escribir a mano un JSON de
   cientos de endpoints. Validar que el JSON abre (`json.load`).
5. Agrupar en carpetas por recurso, en el orden listar, obtener, agregar, modificar, eliminar, combo, otros.

## Variables y autenticación

- Variables de colección: `baseUrl` (API Gateway + context path, p. ej.
  `https://<id>.execute-api.us-east-1.amazonaws.com/dev/tpp-ms-sop-gestion_seguridad-v.1.0.0`), `idToken`, `apiKey`.
- Auth de la colección: **Bearer** `{{idToken}}` (idToken de Cognito; se copia del `localStorage` de MyTPP, clave
  `idToken`). Si el API Gateway usa API Key: cabecera `x-api-key: {{apiKey}}` (en Postman: Authorization → API Key →
  Key `x-api-key`, Value `{{apiKey}}`, Add to Header).
- Nunca dejar tokens, claves ni API keys reales en la colección versionada: solo `{{variables}}` vacías.

## Descripción de cada request

```
Qué hace: <una línea de negocio>
BD: BD_GEVERANDES · SP: palTBL_SEG_SolucionGrd (@cpnID_SolucionTipo = {tipo})
Parámetros: tipo (path, int) – cpnID_SolucionTipo, p. ej. 7 = Web IA
```
