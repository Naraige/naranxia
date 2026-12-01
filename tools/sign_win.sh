#!/usr/bin/env bash
# Signs Windows executables on Linux with jsign (docs/SIGNING.md). Does nothing without WIN_SIGN_STORETYPE.
# Usage: bash tools/sign_win.sh FILE.exe...
# Env (GitHub secrets): WIN_SIGN_STORETYPE (TRUSTEDSIGNING, ESIGNER, DIGICERTONE, PKCS12, ...), WIN_SIGN_KEYSTORE,
#   WIN_SIGN_ALIAS, WIN_SIGN_STOREPASS, WIN_SIGN_CERT_B64 (PKCS12 only), WIN_SIGN_TSA (optional),
#   AZURE_TENANT_ID / AZURE_CLIENT_ID / AZURE_CLIENT_SECRET (TRUSTEDSIGNING only).
# Never prints a secret value.
set -euo pipefail
set +x
if [ -z "${WIN_SIGN_STORETYPE:-}" ]; then
  echo "Windows signing: no WIN_SIGN_STORETYPE secret, skipped"
  exit 0
fi
JSIGN_VER=7.1
TMP="${RUNNER_TEMP:-$(mktemp -d)}"
J="$TMP/jsign-$JSIGN_VER.jar"
[ -f "$J" ] || curl -fsSL -o "$J" "https://github.com/ebourg/jsign/releases/download/$JSIGN_VER/jsign-$JSIGN_VER.jar"

TSA="${WIN_SIGN_TSA:-http://timestamp.digicert.com}"
KS="${WIN_SIGN_KEYSTORE:-}"
export JSIGN_PASS="${WIN_SIGN_STOREPASS:-}"
case "$WIN_SIGN_STORETYPE" in
  TRUSTEDSIGNING)
    TSA="${WIN_SIGN_TSA:-http://timestamp.acs.microsoft.com}"
    JSIGN_PASS=$(curl -fsS -X POST "https://login.microsoftonline.com/$AZURE_TENANT_ID/oauth2/v2.0/token" \
      --data-urlencode "client_id=$AZURE_CLIENT_ID" --data-urlencode "client_secret=$AZURE_CLIENT_SECRET" \
      --data-urlencode grant_type=client_credentials --data-urlencode scope=https://codesigning.azure.net/.default |
      python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])')
    echo "::add-mask::$JSIGN_PASS"
    ;;
  PKCS12)
    KS="$TMP/win-sign.p12"
    (umask 077 && printf %s "${WIN_SIGN_CERT_B64:?}" | base64 -d > "$KS")
    trap 'rm -f "$KS"' EXIT
    ;;
esac

args=(--storetype "$WIN_SIGN_STORETYPE" --storepass env:JSIGN_PASS --tsaurl "$TSA" --tsmode RFC3161
  --alg SHA-256 --name Naranxia --url https://github.com/Naraige/naranxia)
[ -n "$KS" ] && args+=(--keystore "$KS")
[ -n "${WIN_SIGN_ALIAS:-}" ] && args+=(--alias "$WIN_SIGN_ALIAS")
for f in "$@"; do
  java -jar "$J" "${args[@]}" "$f"
  echo "signed $(basename "$f")"
done
