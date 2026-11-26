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
1. Calidad: pruebas y build reales, cobertura de los archivos tocados (sin líneas ni ramas sin cubrir),
   patrones prohibidos y duplicación.
2. Seguridad: secretos en lo modificado, dependencias con CVE CRITICAL/HIGH, lock sincronizado, versiones parchadas.
3. Canalización: scripts npm exigidos, claves nuevas en todos los environment*.ts, secretos por variable.
Entrega una tabla con ✅/❌ por revisión y el veredicto LISTO PARA COMMIT o NO LISTO con lo que hay que corregir.
Informa solo resultados reales. No corrijas nada sin preguntar y no hagas commit.
```
