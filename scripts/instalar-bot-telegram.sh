#!/usr/bin/env bash
# ==============================================================================
# Instalador portable del Bot de Telegram de FGC Vault (systemd)
# Válido para Debian/Ubuntu (VPS, AWS EC2 o equipo local).
#
# Uso:
#   sudo TELEGRAM_BOT_TOKEN="TU_TOKEN" TELEGRAM_ADMIN_CHAT_ID="TU_CHAT_ID" ./scripts/instalar-bot-telegram.sh
# (Si omites TELEGRAM_ADMIN_CHAT_ID, intentará detectarlo del último mensaje al bot).
# ==============================================================================

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script con sudo o como root." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
INSTALL_DIR="/opt/fgc-vault"
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_ADMIN_CHAT_ID="${TELEGRAM_ADMIN_CHAT_ID:-}"

if [[ -z "$TELEGRAM_BOT_TOKEN" ]]; then
  read -rp "Introduce el Token del Bot de Telegram: " TELEGRAM_BOT_TOKEN
fi

if [[ -z "$TELEGRAM_ADMIN_CHAT_ID" ]]; then
  echo "[INFO] Buscando CHAT_ID en las últimas actualizaciones del bot..."
  TELEGRAM_ADMIN_CHAT_ID=$(curl -fsS "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/getUpdates" \
    | grep -oE '"chat":\{"id":-?[0-9]+' | head -n 1 | grep -oE -- '-?[0-9]+$' || true)
  if [[ -n "$TELEGRAM_ADMIN_CHAT_ID" ]]; then
    echo "[OK] CHAT_ID detectado automáticamente."
  else
    echo "[AVISO] Envía un mensaje (/start) a tu bot en Telegram y pulsa Enter."
    read -rp "Pulsa Enter cuando lo hayas enviado (o escribe tu CHAT_ID): " INPUT_ID
    if [[ -n "$INPUT_ID" ]]; then
      TELEGRAM_ADMIN_CHAT_ID="$INPUT_ID"
    else
      TELEGRAM_ADMIN_CHAT_ID=$(curl -fsS "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/getUpdates" \
        | grep -oE '"chat":\{"id":-?[0-9]+' | head -n 1 | grep -oE -- '-?[0-9]+$' || true)
    fi
  fi
fi

if [[ -z "$TELEGRAM_ADMIN_CHAT_ID" ]]; then
  echo "[ERROR] No se pudo obtener TELEGRAM_ADMIN_CHAT_ID. Pásalo como variable." >&2
  exit 1
fi

echo "=== [1/4] Comprobando Node.js y dependencias del proyecto ==="
if ! command -v node >/dev/null 2>&1; then
  echo "[ERROR] Node.js (>=18) no está instalado. Instálalo antes de continuar." >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"
cp -a "$REPO_DIR"/. "$INSTALL_DIR"/
cd "$INSTALL_DIR"
npm install --omit=dev --no-audit --no-fund

echo "=== [2/4] Guardando credenciales protegidas en /etc/fgc-vault/telegram.env ==="
mkdir -p /etc/fgc-vault
cat <<EOF > /etc/fgc-vault/telegram.env
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN}"
TELEGRAM_ADMIN_CHAT_ID="${TELEGRAM_ADMIN_CHAT_ID}"
BOT_PRIVATE_MODE="true"
ENABLE_WEB_BOT="false"
FGC_WEB_URL="https://fgc-vault.onrender.com"
EOF
chmod 600 /etc/fgc-vault/telegram.env

echo "=== [3/4] Instalando unidad systemd fgc-vault-bot.service ==="
cp "${REPO_DIR}/config/telegram/fgc-vault-bot.service.example" /etc/systemd/system/fgc-vault-bot.service
systemctl daemon-reload
systemctl enable --now fgc-vault-bot.service

echo "=== [4/4] Bot instalado y activo ==="
systemctl status fgc-vault-bot.service --no-pager || true
