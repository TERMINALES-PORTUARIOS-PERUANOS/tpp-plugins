# Servicio + interfaces para un backend TPP

## 1. Leer el contrato en el backend (no adivinar)

Abre el controller y los modelos Java del `tpp-ms-*` correspondiente: ruta base, método HTTP, `@RequestBody`/`@RequestParam`, obligatorios (mira el service), y los nombres JSON exactos (`@JsonProperty`: `cpnID_Chofer`, `cpcBreveteChofer`, `IDTicketIngreso`…). Respuestas `Resultado<T>` ⇒ `{ codigo, mensaje, datos }`.

## 2. URL base y environment

El `environment` tiene una clave por microservicio, **con nombres distintos según el front**: `api_neg_mge_maestra` (placa_flota, visor_direccionamiento) vs `neg_mge_maestra` (ingreso_vehicular); también `ingreso_vehicular`, `neg_cita`, `neg_ocr`, `pesaje_balanza_api`, `direccionamiento`. Usa la clave existente del front. Si el microservicio es nuevo, agrega la clave en **todos** los archivos (`environment.ts`, `.dev`, `.qa`, `.prod`, `.preprd`) con la URL local en `environment.ts` (`http://localhost:<puerto>/<context-path>`) y la de API Gateway en los demás (pídela al usuario; no la inventes).

## 3. Interfaces (`core/models/interfaces/<entidad>.interface.ts`)

- Prefijo `I` en placa_flota/checker (`ITransporteTerrestre`); en ingreso hay `models/*.ts` sin prefijo.
- Una interfaz por respuesta (`ITransporteLicenciaLst`, `…Obt`), una por request (`ITransporteLicenciaRequest`) y una de **params de filtro** (`IGetXRequestParams`) para usar como `Partial<>`.
- Campos opcionales con `?`; mantén los nombres del JSON del backend (no los camelCases).

## 4. Servicio

```ts
@Injectable({ providedIn: 'root' })
export class MgeMaestraXxxService {
	private readonly apiUrl = environment.api_neg_mge_maestra + '/maestra/xxx/v1';
	private readonly httpClient = inject(HttpClient);

	lstXxx(params: Partial<IGetXxxRequestParams> = {}): Observable<IXxxLst[]> {
		return this.httpClient.post<IXxxLst[]>(`${this.apiUrl}/listar`, params).pipe(first());
	}
	obtXxx(id: number): Observable<IXxxObt> {
		return this.httpClient.get<IXxxObt>(`${this.apiUrl}/obtener`, { params: { cpnID_Xxx: id } }).pipe(first());
	}
	createXxx(data: Partial<IXxxRequest>): Observable<IXxxResultado> {
		return this.httpClient.post<IXxxResultado>(`${this.apiUrl}/agregar`, data).pipe(first());
	}
	updateXxx(data: Partial<IXxxRequest>): Observable<IXxxResultado> {
		return this.httpClient.post<IXxxResultado>(`${this.apiUrl}/modificar`, data).pipe(first());
	}
}
```
- En ingreso el estilo es constructor DI (`constructor(private readonly http: HttpClient)`) y `HttpParams` para GET; copia el estilo del front destino.
- Defaults de negocio (p. ej. `cpnIncluirApoyo: true`) se mezclan con `...requestParams` en el servicio, no en el componente.
- Nada de lógica de UI ni `MessageService` en el servicio.
- Nombre de archivo: `<backend>-<entidad>.service.ts` (`mge-maestra-transporte-licencia.service.ts`).

## 5. Spec (`HttpTestingController`)

`provideHttpClient()` + `provideHttpClientTesting()`; un `it` por método: verifica `req.request.method`, la URL (`${env…}/…`), `req.request.body` o `params`, `flush(mock)`, y un `it` de error (`flush('x', { status: 500, statusText: '…' })`). `afterEach(() => httpMock.verify())`.

## 6. Uso en el componente

Siempre con `next` y `error`; si un paso secundario falla, el flujo principal continúa con valores vacíos. Búsquedas por texto: normaliza (mayúsculas, sin `-`) y filtra coincidencia exacta si el backend usa LIKE.

No hagas commit salvo petición; ejemplos curl/Postman solo al terminar y si los piden (skill `tpp:postman`).
