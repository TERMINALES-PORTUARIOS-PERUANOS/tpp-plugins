> Equivale a: `/tpp:pre-commit [archivos o carpeta]`

# Revisión antes de commitear

> Cómo usarlo: abre Claude Code en el repo con los cambios pendientes. Con el plugin instalado basta con el comando de
> arriba. Sin plugin, pega el bloque.

## Datos
- Alcance: <cambios pendientes | archivos o carpeta concretos>

---

```text
Antes de commitear, revisa los cambios pendientes de este repo con las skills tpp:sonar,
tpp:seguridad-dependencias y tpp:canalizacion-aws:
0. Remoto (primero): git fetch y compara con la rama remota; si estoy por detrás, muéstrame los commits y
   pregúntame antes de hacer git pull --rebase --autostash. Si hay conflictos, no los resuelvas: lístalos y detente.
1. Calidad: pruebas y build reales, cobertura de los archivos tocados (sin líneas ni ramas sin cubrir),
   patrones prohibidos y duplicación.
2. Seguridad: secretos en lo modificado; en front, SIEMPRE npm audit --omit=dev --audit-level=high con las
   supresiones de la canalización (HIGH/CRITICAL restante = NO LISTO). Un HIGH/CRITICAL suprimido que tiene
   versión corregida también es NO LISTO: Dependency-Check suprime por CVE y lo reprueba igual. Lock
   sincronizado; versiones parchadas.
3. Canalización: scripts npm exigidos, claves nuevas en todos los environment*.ts, secretos por variable.
4. Al final, git fetch otra vez: solo avísame si llegaron commits nuevos.
Entrega una tabla con ✅/❌ por revisión y el veredicto LISTO PARA COMMIT o NO LISTO con lo que hay que corregir.
Informa solo resultados reales. No corrijas nada sin preguntar y no hagas commit.
```
