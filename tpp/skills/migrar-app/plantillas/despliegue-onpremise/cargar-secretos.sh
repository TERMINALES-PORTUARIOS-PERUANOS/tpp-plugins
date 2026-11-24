#!/usr/bin/env bash
# Genera .env (modo 600) leyendo los secretos de SSM Parameter Store. No deja nada en el historial ni en el repo.
# Requiere: aws cli con ssm:GetParameter sobre estos parámetros (y kms:Decrypt si usan una clave propia).
# Parámetros de Parameter Store de Contratos TPP. Se pueden sobrescribir con variables: P_DB, P_JWT, P_ADMIN, DOMINIO, PUERTO.
set -euo pipefail
umask 077

DIR="$(cd "$(dirname "$0")" && pwd)"
REGION="${AWS_REGION:-$(aws configure get region 2>/dev/null || true)}"
[ -n "$REGION" ] || { echo "Defina AWS_REGION (ej.: export AWS_REGION=us-east-1)" >&2; exit 1; }

P_DB="${P_DB:-tpp-bd-gestion-contratos-password}"
P_JWT="${P_JWT:-jwt-gestion-contratos-secret}"
P_ADMIN="${P_ADMIN:-tpp-admin-gestion-contratos-password}"
DOMINIO="${DOMINIO:-gestioncontratos.tpp.com.pe}"
PUERTO="${PUERTO:-8090}"

leer() { aws ssm get-parameter --region "$REGION" --name "$1" --with-decryption --query Parameter.Value --output text; }

# validar <nombre-del-parametro> <contenido> <largo-minimo>  (nunca imprime el contenido)
validar() {
  case "$2" in
    *"'"*|*$'\n'*) echo "El contenido de '$1' tiene una comilla simple o salto de línea; no es seguro dentro de un .env." >&2; exit 1 ;;
  esac
  [ "${#2}" -ge "$3" ] || { echo "El contenido de '$1' debe tener al menos $3 caracteres (tiene ${#2})." >&2; exit 1; }
}

# Asignación previa: si algún parámetro falla, set -e corta aquí y no se escribe un .env incompleto
DB_PASSWORD="$(leer "$P_DB")";           validar "$P_DB" "$DB_PASSWORD" 12
TPP_JWT_SECRET="$(leer "$P_JWT")";       validar "$P_JWT" "$TPP_JWT_SECRET" 32
TPP_ADMIN_PASSWORD="$(leer "$P_ADMIN")"; validar "$P_ADMIN" "$TPP_ADMIN_PASSWORD" 12

TMP="$(mktemp "$DIR/.env.XXXXXX")"
# Comillas simples: compose no interpreta $ dentro de ellas
cat > "$TMP" <<ENV
PUERTO=$PUERTO
BIND_IP=127.0.0.1
TPP_URL_PUBLICA=https://$DOMINIO
DB_PASSWORD='$DB_PASSWORD'
TPP_JWT_SECRET='$TPP_JWT_SECRET'
TPP_ADMIN_PASSWORD='$TPP_ADMIN_PASSWORD'
ENV
chmod 600 "$TMP"
mv -f "$TMP" "$DIR/.env"
echo ".env generado: $(grep -c '=' "$DIR/.env") variables, modo $(stat -c %a "$DIR/.env")  ($DOMINIO → 127.0.0.1:$PUERTO)"
