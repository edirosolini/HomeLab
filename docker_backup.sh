#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Este script debe ejecutarse como root."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

if [[ -f "$ENV_FILE" ]]; then
  set -a
  source "$ENV_FILE"
  set +a
fi

DEFAULT_PATH="${DEFAULT_PATH:-./data}"
BACKUP_PATH="$SCRIPT_DIR/backup"
RETENTION_DAYS=14
DATE="$(date +%Y-%m-%d)"
HOST="$(hostname)"

# Resolver DEFAULT_PATH a ruta absoluta si viene relativa
if [[ "$DEFAULT_PATH" != /* ]]; then
  DEFAULT_PATH="$SCRIPT_DIR/$DEFAULT_PATH"
fi

mkdir -p "$BACKUP_PATH"

cleanup() {
  echo "Levantando contenedores..."
  cd "$SCRIPT_DIR"
  docker compose up -d
}
trap cleanup EXIT

echo "=== Backup iniciado: $(date) ==="
echo "Bajando contenedores..."
cd "$SCRIPT_DIR"
docker compose down

tar \
  --exclude="./backup" \
  -czpf "$BACKUP_PATH/${HOST}-docker-backup-${DATE}.tar.gz" \
  -C "$(dirname "$DEFAULT_PATH")" \
  "$(basename "$DEFAULT_PATH")"

echo "Backup creado:"
ls -lh "$BACKUP_PATH/${HOST}-docker-backup-${DATE}.tar.gz"

echo "Limpiando backups viejos..."
find "$BACKUP_PATH" -type f -name "*docker-backup-*.tar.gz" -mtime +"$RETENTION_DAYS" -delete

echo "=== Backup finalizado: $(date) ==="