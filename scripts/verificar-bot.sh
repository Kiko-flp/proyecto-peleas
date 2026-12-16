#!/usr/bin/env bash
set -euo pipefail

echo "=== Verificación del entorno del Bot de Telegram (FGC Vault) ==="
command -v node >/dev/null 2>&1 && node -v || { echo "[ERROR] Falta node"; exit 1; }

if [[ -f /etc/fgc-vault/telegram.env ]]; then
  echo "[OK] /etc/fgc-vault/telegram.env presente (permisos: $(stat -c '%a' /etc/fgc-vault/telegram.env))"
else
  echo "[AVISO] No existe /etc/fgc-vault/telegram.env (ejecuta sudo ./scripts/instalar-bot-telegram.sh)"
fi

if systemctl list-unit-files | grep -q '^fgc-vault-bot\.service'; then
  systemctl is-active fgc-vault-bot.service || true
else
  echo "[AVISO] fgc-vault-bot.service no está instalado todavía."
fi
