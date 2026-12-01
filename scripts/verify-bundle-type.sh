#!/usr/bin/env bash
set -euo pipefail

LOG="${1:?uso: verify-bundle-type.sh <log do tauri build> <pasta bundle>}"
BUNDLE_DIR="${2:?uso: verify-bundle-type.sh <log do tauri build> <pasta bundle>}"
TOKEN='__TAURI_BUNDLE_TYPE_VAR_'

fail() {
  echo "::error::$1"
  exit 1
}

[ -s "$LOG" ] || fail "Log do build não encontrado ou vazio: $LOG"
[ -d "$BUNDLE_DIR" ] || fail "Pasta de pacotes não encontrada: $BUNDLE_DIR"

if grep -qi 'Failed to add bundler type' "$LOG"; then
  fail 'O Tauri não gravou o tipo do pacote no binário e a atualização automática não vai funcionar'
fi

shopt -s nullglob
for deb in "$BUNDLE_DIR"/deb/*.deb; do
  types="$(dpkg-deb --fsys-tarfile "$deb" | grep -aoE "${TOKEN}(DEB|RPM|APP|MSI|NSS|UNK)" | sort -u || true)"
  if [ "$types" != "${TOKEN}DEB" ]; then
    fail "$(basename "$deb") tem o tipo '${types:-ausente}', esperado '${TOKEN}DEB'"
  fi
done

echo 'Tipo dos pacotes conferido'
