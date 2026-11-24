# Plantillas de código ya probado

Código real de los repos TPP que ya pasó pruebas, Sonar y uso real. **Cópialo y adáptalo** en lugar de escribirlo de cero.

| Carpeta | Origen | Para qué |
| --- | --- | --- |
| `test/` | `tpp-ms-sop-gestion_seguridad` | Prueba que registra un mapper MyBatis sin BD |

`test/SolucionMapperTest.java`: registra el mapper en una `Configuration` de MyBatis (valida `@Results`/`@ResultMap` sin BD ni Spring).
