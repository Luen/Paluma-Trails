#!/usr/bin/env bash
# Load the store-upload secrets that .github/workflows/release.yml uses into the
# GitHub repository. Values are piped from local files or arguments to the gh
# CLI and are never printed. Re-run it to rotate a key.
#
# Usage:
#   tool/set_store_secrets.sh play <service-account.json>
#   tool/set_store_secrets.sh apple <AuthKey_XXXXXXXXXX.p8> <issuer-id> <team-id>
#
# The Apple key ID is read from the file name. See docs/signing.md.
set -euo pipefail

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 1; }
put() { gh secret set "$1" >/dev/null && echo "  set $1"; }

case "${1:-}" in
  play)
    [[ $# -eq 2 && -f "$2" ]] || usage
    grep -q '"type": *"service_account"' "$2" || { echo "$2 is not a service-account key." >&2; exit 1; }
    put PLAY_SERVICE_ACCOUNT_JSON < "$2"
    ;;
  apple)
    [[ $# -eq 4 && -f "$2" ]] || usage
    grep -q 'BEGIN PRIVATE KEY' "$2" || { echo "$2 is not a .p8 private key." >&2; exit 1; }
    key_id="$(basename "$2" .p8)"
    key_id="${key_id#AuthKey_}"
    base64 < "$2" | tr -d '\n' | put APP_STORE_CONNECT_API_KEY_BASE64
    printf %s "$key_id" | put APP_STORE_CONNECT_KEY_ID
    printf %s "$3" | put APP_STORE_CONNECT_ISSUER_ID
    printf %s "$4" | put APPLE_TEAM_ID
    ;;
  *) usage ;;
esac
