#!/usr/bin/env bash
# TPP · Gestión de Contratos · despliegue de una imagen nueva en el servidor (172.23.56.211).
# Uso (en la carpeta de despliegue, p. ej. /opt/.tpp-contratos-v3, con el .tar y su .sha256.txt copiados ahí):
#   ./desplegar.sh 3.0.0-tpp3
# Hace: verifica la huella del .tar, carga la imagen (si no está), respalda docker-compose.yml, cambia la etiqueta,
# recrea solo el contenedor app (la BD no se toca), espera a que esté sano y comprueba el ingreso desde MyTPP.
set -euo pipefail
cd "$(dirname "$0")"

V='\033[32m'; A='\033[33m'; R='\033[31m'; N='\033[0m'
ok()    { echo -e "  ${V}OK${N}  $1"; }
aviso() { echo -e "  ${A}!${N}   $1"; }
falla() { echo -e "  ${R}ERROR${N} $1"; exit 1; }

VERSION="${1:-}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+-tpp[0-9]+$ ]] || falla "Indique la versión, p. ej.: ./desplegar.sh 3.0.0-tpp3"
IMAGEN="tpp-contratos:$VERSION"
TAR="tpp-contratos-$VERSION.tar"
HUELLA="tpp-contratos-$VERSION.sha256.txt"
PUERTO_APP="$(grep -E '^PUERTO=' .env 2>/dev/null | cut -d= -f2 || true)"; PUERTO_APP="${PUERTO_APP:-8090}"

[ -f docker-compose.yml ] || falla "No hay docker-compose.yml en $(pwd)."
[ -f .env ] || falla "No hay .env: ejecute primero ./cargar-secretos.sh"

# 1) Imagen
if docker image inspect "$IMAGEN" >/dev/null 2>&1; then
  ok "La imagen $IMAGEN ya está cargada."
else
  [ -f "$TAR" ] || falla "No está la imagen $IMAGEN ni el archivo $TAR en $(pwd)."
  if [ -f "$HUELLA" ]; then
    esperada="$(cut -d' ' -f1 "$HUELLA" | tr -d '\r\n')"
    real="$(sha256sum "$TAR" | cut -d' ' -f1)"
    [ "$esperada" = "$real" ] || falla "La huella de $TAR no coincide (esperada $esperada, real $real). Vuelva a copiarlo."
    ok "Huella SHA-256 de $TAR correcta."
  else
    aviso "No está $HUELLA: no se pudo verificar la huella del .tar."
  fi
  docker load -i "$TAR" >/dev/null
  ok "Imagen $IMAGEN cargada."
fi

# 2) docker-compose.yml con la etiqueta nueva (con respaldo para volver atrás)
RESPALDO="docker-compose.yml.$(date +%Y%m%d-%H%M%S).bak"
cp docker-compose.yml "$RESPALDO"
ANTERIOR="$(grep -oE 'tpp-contratos:[0-9]+\.[0-9]+\.[0-9]+-tpp[0-9]+' docker-compose.yml | head -1 || true)"
sed -i -E "s#tpp-contratos:[0-9]+\.[0-9]+\.[0-9]+-tpp[0-9]+#$IMAGEN#" docker-compose.yml
docker compose config -q || { cp "$RESPALDO" docker-compose.yml; falla "docker-compose.yml no es válido; se restauró el anterior."; }
ok "docker-compose.yml: ${ANTERIOR:-?} → $IMAGEN (respaldo: $RESPALDO)"

# 3) Recrear solo la aplicación
docker compose up -d app >/dev/null
echo -n "  Esperando a que la aplicación esté sana"
sano=""
for _ in $(seq 1 60); do
  if curl -fs "http://127.0.0.1:$PUERTO_APP/actuator/health/liveness" 2>/dev/null | grep -q '"UP"'; then sano=1; break; fi
  echo -n "."; sleep 5
done
echo
if [ -z "$sano" ]; then
  docker compose logs app --no-color --tail 40 || true
  falla "La aplicación no respondió en 5 minutos. Para volver atrás: cp $RESPALDO docker-compose.yml && docker compose up -d app"
fi
ok "Aplicación en línea con $IMAGEN."

# 4) Ingreso desde MyTPP
CONFIG="$(curl -fs "http://127.0.0.1:$PUERTO_APP/api/v1/auth/config" || true)"
echo "      auth/config: $CONFIG"
if echo "$CONFIG" | grep -q '"PORTAL"'; then
  ok "Modo PORTAL activo: la aplicación acepta el idToken de MyTPP."
else
  aviso "El modo PORTAL no está activo: revise TPP_AUTH_MODOS y TPP_PORTAL_ISSUER en docker-compose.yml."
fi
EMISOR="$(docker compose exec -T app printenv TPP_PORTAL_ISSUER 2>/dev/null | tr -d '\r' || true)"
if [ -n "$EMISOR" ] && docker compose exec -T app wget -qO- -T 10 "$EMISOR/.well-known/jwks.json" 2>/dev/null | grep -q '"keys"'; then
  ok "El contenedor llega a Cognito ($EMISOR)."
else
  aviso "El contenedor no pudo leer $EMISOR/.well-known/jwks.json: sin salida HTTPS a Cognito todas las opciones darán 401."
fi

echo
echo "  Listo. Abra Contratos desde MyTPP (cierre sesión y vuelva a entrar si le asignaron un perfil nuevo)."
echo "  Volver atrás: cp $RESPALDO docker-compose.yml && docker compose up -d app"
