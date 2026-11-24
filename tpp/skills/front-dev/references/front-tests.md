# Tests frontend TPP (Karma/Jasmine)

## Estilo del repo

- Tabs, `describe` / `it('should …')`, `jasmine.createSpyObj<Servicio>('Servicio', ['metodo'])`.
- HTTP real de servicios: `provideHttpClient()` + `provideHttpClientTesting()` + `HttpTestingController` (`expectOne(url)`, `req.request.method/body`, `flush`, `httpMock.verify()` en `afterEach`).
- Componentes con `providers: [MessageService]` a nivel de componente: usa `.overrideComponent(Comp, { set: { providers: [{ provide: MessageService, useValue: spy }] } })` (el spy necesita `messageObserver` y `clearObserver` si hay `p-toast`).
- Router: `{ provide: Router, useValue: routerSpy }` y `ActivatedRoute` stub `{ queryParams: of({}) }`.

## Cómo correr un subconjunto (Windows)

```bash
cd <repo-front>
timeout 580 npx ng test --watch=false --browsers=ChromeHeadless \
  --include='src/app/views/visor/**/*.spec.ts' \
  --include='src/app/services/maestra.service.spec.ts' 2>&1 \
  | grep -v "Executed [0-9]* of" | grep -E "FAILED|TOTAL|error TS|Expected|Error:" | sort -u
```
Si Chrome no se encuentra: `export CHROME_BIN="C:/Program Files/Google/Chrome/Application/chrome.exe"`. Para ver el detalle de un fallo, vuelve a correr solo ese spec y muestra `-A6` tras `FAILED`.

## Trampas conocidas

| Síntoma | Causa | Solución |
|---|---|---|
| `Expected false to be true` en `input.disabled` | `[disabled]` junto a `ngModel` se aplica en una promesa | `await fixture.whenStable(); fixture.detectChanges();` antes de afirmar |
| `Cannot override provider when the test module has already been instantiated` | `TestBed.overrideProvider` después de `createComponent`/`inject` | en una prueba anidada usa `spyOn(TestBed.inject(Servicio), 'metodo')` |
| `No se encontró el botón "X"` con selector `p-button[label="X"]` | con `[label]="expr"` Angular no crea el atributo `label` | buscar por texto (`textContent`) o por `By.directive(ButtonDirective)`/`componentInstance.label` |
| `NullInjectorError: HttpClient` al inyectar un servicio real | falta `provideHttpClient()` en el TestBed | agregarlo (y `provideHttpClientTesting()`) |
| Botones del footer de `p-dialog` se desplazan | el dialog renderiza un `p-button` de cierre en el header | buscar por `componentInstance.label`, no por índice |
| Test de "toggle" falla tras cambiar el estado inicial | `setEstado` alterna (aprobado→pendiente si ya era aprobado) | ajustar la expectativa o no re-seleccionar |
| `fakeAsync` + `setTimeout` en el componente | timers pendientes | `tick()` / `tick(ms)`; `flush()` al final |

## Qué cubrir siempre

- Camino feliz, resultado vacío/no encontrado, error del servicio (toast + estado de carga en `false`), y la **navegación** exacta (`toHaveBeenCalledOnceWith([...], { relativeTo, queryParams })`).
- Para servicios: método HTTP, URL, body/params y propagación de error (`flush('x', { status: 500, statusText: '…' })`).

## Fallos previos vs nuevos

Antes de dar un fallo por causado por tu cambio, mira si el test toca lo que modificaste (p. ej. un selector de botones que no tocaste). Reporta por separado "mis cambios" y "ya fallaban", con el motivo si lo conoces. No "arregles" tests ajenos que cambian lógica sin preguntar.
