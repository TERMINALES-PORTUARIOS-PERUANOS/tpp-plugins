# Despliegue on-premise de una aplicación migrada (Docker + nginx)

Ejemplo real: Contratos (`gestioncontratos.tpp.com.pe`, servidor 172.23.56.211). Copiar y cambiar nombre de la
aplicación, dominio, puertos, parámetros de SSM y valores de MyTPP. Detalle y diagnóstico: skill `tpp:integracion-mytpp`
("Aplicación migrada desplegada en un servidor propio").

| Archivo | Dónde va | Para qué |
| --- | --- | --- |
| `Dockerfile` | raíz del proyecto | Compila front (con `ARG FRONT_AMBIENTE` = `produccion` o `desa`) y back; imagen JRE sin privilegios |
| `construir-imagen.ps1` | PC | `-Version X.Y.Z-tppN -Ambiente desa` → `salida/*.tar` + `.sha256.txt` (con pruebas opcionales) |
| `docker-compose.servidor.yml` | servidor, como `docker-compose.yml` | BD + app endurecida (solo loopback, `read_only`, límites); configuración de MyTPP como valores por defecto |
| `cargar-secretos.sh` | servidor | Genera el `.env` solo con secretos desde SSM Parameter Store (lo reescribe entero) |
| `desplegar.sh` | servidor | `./desplegar.sh X.Y.Z-tppN`: huella, `docker load`, etiqueta, recrea `app`, salud, PORTAL y Cognito, vuelta atrás |
| `nginx-app.conf` | `/etc/nginx/conf.d/` | HTTPS, cabeceras y CSP con `connect-src` de `tpp-app-core` |

Orden: 1) `./cargar-secretos.sh` (primera vez o al rotar secretos) 2) `./desplegar.sh <versión>` 3) `sudo nginx -t &&
sudo systemctl reload nginx` si cambió el `.conf`.
