#!/usr/bin/env bash
set -euo pipefail

TAG="${1:?uso: release-downloads.sh <tag>}"
REPO="${REPO:-${GITHUB_REPOSITORY:?defina REPO=dono/repositorio}}"
VERSION="${TAG#v}"
APP="${APP:-No.Ponto}"
BASE="https://github.com/$REPO/releases/download/$TAG"
START='<!-- downloads:start -->'
END='<!-- downloads:end -->'
LOG_START='<!-- changelog:start -->'
LOG_END='<!-- changelog:end -->'

ASSETS="$(gh release view "$TAG" -R "$REPO" --json assets -q '.assets[].name')"

link() {
  local label="$1" file="$2"
  if grep -qxF "$file" <<<"$ASSETS"; then
    printf '[%s](%s/%s)' "$label" "$BASE" "$file"
  fi
}

table() {
  echo "| Arquitetura | Windows | Linux |"
  echo "|---|---|---|"
  echo "| x86-64 (64-bit) | $(link EXE "${APP}_${VERSION}_x64-setup.exe") $(link MSI "${APP}_${VERSION}_x64_en-US.msi") | $(link DEB "${APP}_${VERSION}_amd64.deb") $(link RPM "${APP}-${VERSION}-1.x86_64.rpm") $(link AppImage "${APP}_${VERSION}_amd64.AppImage") |"
}

changelog() {
  local previous range
  previous="$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' "$TAG^" 2>/dev/null || true)"
  range="$TAG"
  if [ -n "$previous" ]; then
    range="$previous..$TAG"
  fi
  echo "### Changelog"
  echo
  git log --no-merges --abbrev=7 --format='%h %H %s' "$range" | while read -r short full subject; do
    printf -- '- %s ([`%s`](https://github.com/%s/commit/%s))\n' "$subject" "$short" "$REPO" "$full"
  done
}

without_block() {
  awk -v s="$1" -v e="$2" '
    $0 == s { skip = 1; next }
    $0 == e { skip = 0; next }
    !skip { print }
  '
}

block="$(printf '%s\n\n%s\n\n%s\n\n%s\n\n%s\n\n%s' "$START" "$(table)" "$END" "$LOG_START" "$(changelog)" "$LOG_END")"
body="$(gh release view "$TAG" -R "$REPO" --json body -q .body | tr -d '\r')"
rest="$(without_block "$START" "$END" <<<"$body" | without_block "$LOG_START" "$LOG_END" | sed '/./,$!d')"

if [ -n "$rest" ]; then
  new_body="$(printf '%s\n\n%s' "$block" "$rest")"
else
  new_body="$block"
fi

if [ "${DRY_RUN:-0}" = 1 ]; then
  printf '%s\n' "$new_body"
  exit 0
fi

notes="$(mktemp)"
trap 'rm -f "$notes"' EXIT
printf '%s\n' "$new_body" > "$notes"
gh release edit "$TAG" -R "$REPO" --notes-file "$notes"
