#!/usr/bin/env bash
# Pubblica questo repo su GitHub (repo + topics + release v1.0.0 con i due zip).
#
# Autenticazione: serve un token GitHub con scope "repo" (classic) oppure
# "Contents: read/write" + "Administration: read/write" (fine-grained) nella
# variabile d'ambiente GITHUB_TOKEN (o GH_TOKEN). Il token non va MAI scritto
# in un file del repo né incollato in chat.
#
# Uso:
#   GITHUB_TOKEN=... ./scripts/publish.sh
#   REPO_NAME=mio-nome TAG=v1.0.0 VISIBILITY=public ./scripts/publish.sh
set -euo pipefail

REPO_NAME="${REPO_NAME:-lavender-nethunter-android17}"
TAG="${TAG:-v1.0.0}"
VISIBILITY="${VISIBILITY:-public}"
DESCRIPTION="Kali NetHunter kernel for Xiaomi Redmi Note 7 (lavender) on crDroid 13.1 / Android 17 — monitor mode + injection via USB adapters"

export PATH="$HOME/.local/bin:$PATH"

TOKEN="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
if [ -z "$TOKEN" ]; then
  cat >&2 <<'MSG'
ERRORE: manca GITHUB_TOKEN (o GH_TOKEN) nell'ambiente.

Crea un token con scope "repo" e passalo alzando la variabile solo per questo comando:
  GITHUB_TOKEN=ghp_xxx ./scripts/publish.sh
Non salvarlo in nessun file di questo repo.
MSG
  exit 1
fi
export GH_TOKEN="$TOKEN"

command -v gh >/dev/null 2>&1 || { echo "ERRORE: gh non installato (https://cli.github.com)" >&2; exit 1; }

cd "$(dirname "$0")/.."
ROOT="$PWD"

Z_NETHUNTER="$ROOT/kernel-lavender-nethunter-drhacker-r416.zip"
Z_VANILLA="$ROOT/kernel-lavender-vanilla-r416.zip"

echo "==> Verifica zip e hash"
for f in "$Z_NETHUNTER" "$Z_VANILLA"; do
  [ -f "$f" ] || { echo "ERRORE: manca $f (copialo in questa cartella)" >&2; exit 1; }
done
sha256sum -c SHA256SUMS

echo "==> Chi sono io su GitHub"
OWNER="$(gh api user --jq .login)"
echo "    utente: $OWNER"

if gh repo view "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
  echo "==> Il repo $OWNER/$REPO_NAME esiste già: push"
  git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$OWNER/$REPO_NAME.git"
  git push -u origin main
else
  echo "==> Creo il repo $OWNER/$REPO_NAME ($VISIBILITY)"
  gh repo create "$OWNER/$REPO_NAME" "--$VISIBILITY" --description "$DESCRIPTION" \
    --source=. --remote=origin --push
fi

echo "==> Description e topics"
gh repo edit "$OWNER/$REPO_NAME" --description "$DESCRIPTION" \
  --add-topic kali-linux --add-topic nethunter --add-topic lavender \
  --add-topic redmi-note-7 --add-topic sdm660 --add-topic android17 \
  --add-topic crdroid --add-topic kernel --add-topic monitor-mode \
  --add-topic wifi-injection --add-topic penetration-testing

echo "==> Release $TAG"
if gh release view "$TAG" --repo "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
  echo "    release già presente: aggiorno gli asset"
  gh release upload "$TAG" --repo "$OWNER/$REPO_NAME" --clobber "$Z_NETHUNTER" "$Z_VANILLA"
else
  gh release create "$TAG" --repo "$OWNER/$REPO_NAME" \
    --title "v1.0.0 — kernel NetHunter per lavender su Android 17" \
    --notes-file RELEASE-v1.0.0.md \
    "$Z_NETHUNTER" "$Z_VANILLA"
fi

echo
echo "Fatto: https://github.com/$OWNER/$REPO_NAME"
echo "Release: https://github.com/$OWNER/$REPO_NAME/releases/tag/$TAG"
