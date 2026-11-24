# Componente nuevo (modal, filtro, buscador, etc.)

## Dónde ponerlo

- **Específico de una pantalla** → `src/app/components/<nombre>/` (modales: `modal-placa`, `modal-cambiar-estado`, `modal-importar-masa`, `modal-ingreso-placa`, `modal-rechazar-ingreso`; filtros: `filtros`).
- **Reutilizable por varias pantallas** → `src/app/shared/components/<nombre>/` (`buscador`, `table-empty`, `table-loading`, `info-item`, `info-tag`, `info-title`, `icon-circle`, `fileupload`…). Íconos propios en `shared/icons/`.
- **Subpasos de un flujo** → dentro de la vista (`views/validacion/paso-1-datos`, `validacion-embarque`, `validacion-vacio-transito`).
Revisa si ya existe uno parecido **antes** de crear.

## Anatomía

```ts
@Component({
	selector: 'app-modal-xxx',
	imports: [DialogModule, ButtonModule, FormsModule, InputTextModule, SelectModule],
	templateUrl: './modal-xxx.component.html',
	styles: ``,
})
export class ModalXxxComponent implements OnChanges {
	@Input() visible = false;
	@Input() editData: Fila | null = null;      // null = alta
	@Input() catalogo: ICatalogo[] = [];
	@Output() visibleChange = new EventEmitter<boolean>();
	@Output() guardar = new EventEmitter<Partial<IXxxRequest>>();

	get isEditMode(): boolean { return this.editData !== null; }
	ngOnChanges(c: SimpleChanges) { /* carga editData al formulario; si pasa a null → resetForm() */ }
	close() { this.visible = false; this.visibleChange.emit(this.visible); }
	onGuardar() { /* valida → emit(data) → close() */ }
}
```
Uso en el padre: `<app-modal-xxx [(visible)]="showModal" [editData]="editing" (guardar)="onGuardar($event)" />`.

## Reglas del patrón

1. **Presentacional**: el modal no llama servicios de guardado; emite el payload y el padre decide (excepto componentes de búsqueda propios, p. ej. `modal-ingreso-placa`, que emite `embarquePlacaBuscada` / `vacioPlacaBuscada` en vez de navegar por su cuenta).
2. **Dos vías para `visible`**: `@Input() visible` + `@Output() visibleChange` para `[(visible)]`; cierra con `close()`.
3. **Formulario simple con `FormsModule`** (`ngModel`) y validación en método (`isPlacaValida`, regex `^[A-Z][A-Z0-9]{2}-?\d{3}$` para placas); errores solo tras "tocar" el campo (`xxxTocado`) o al llegar al largo completo.
4. **Agregar un `@Output`** nuevo: edita primero el hijo y luego el padre; actualiza los specs del hijo que esperaban el comportamiento anterior (p. ej. navegación directa) y agrega uno para el evento.
5. **PrimeNG 21**: `p-dialog`, `p-button`, `p-select` (no dropdown), `p-autocomplete` (`completeMethod` → emite `searchPlacas`), `p-checkbox`, `p-datepicker`, `p-inputgroup`/`p-inputgroup-addon` para input + botón. `p-dialog` renderiza su propio botón de cierre.
6. **Estilos**: Tailwind + clases `tpp-*`; errores `text-red-600` + `role="alert"`; estados `status` con `role="status"`; botones con `aria-label` si solo llevan icono.
7. **Accesibilidad mínima**: `<label for>` + `id`, `aria-required`, `[invalid]`.
8. Entradas deshabilitadas con `ngModel`: usa `[disabled]` (se aplica asíncrono; ver trampa en `front-tests.md`).

## Spec

`TestBed` con el componente standalone; `fixture.componentRef.setInput('editData', …)` para inputs; `spyOn(component.guardar, 'emit')` para outputs; para modales `p-dialog` ubica botones por `componentInstance.label`. Casos: alta, edición precarga, reset al pasar a alta, validación inválida no emite, cerrar emite `visibleChange(false)`.
