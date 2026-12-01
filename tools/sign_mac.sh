#!/usr/bin/env bash
# Signs (and notarizes when the API key is there) macOS app bundles on Linux with rcodesign (docs/SIGNING.md).
# Does nothing without MAC_CERT_P12_B64. Usage: bash tools/sign_mac.sh path/Naranxia.app...
# Env (GitHub secrets): MAC_CERT_P12_B64, MAC_CERT_PASSWORD, MAC_NOTARY_ISSUER, MAC_NOTARY_KEY_ID, MAC_NOTARY_KEY_P8_B64.
# Never prints a secret value.
set -euo pipefail
set +x
if [ -z "${MAC_CERT_P12_B64:-}" ]; then
  echo "macOS signing: no MAC_CERT_P12_B64 secret, skipped"
  exit 0
fi
RCODESIGN_VER=0.29.0
TMP="${RUNNER_TEMP:-$(mktemp -d)}"
R="$TMP/rcodesign"
if [ ! -x "$R" ]; then
  N="apple-codesign-$RCODESIGN_VER-x86_64-unknown-linux-musl"
  curl -fsSL "https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign%2F$RCODESIGN_VER/$N.tar.gz" |
    tar -xz -C "$TMP" "$N/rcodesign"
  mv "$TMP/$N/rcodesign" "$R"
fi
ENT="$(cd "$(dirname "$0")/.." && pwd)/apps/desktop/entitlements.mac.plist"
umask 077
printf %s "$MAC_CERT_P12_B64" | base64 -d > "$TMP/mac.p12"
printf %s "${MAC_CERT_PASSWORD:-}" > "$TMP/mac.pw"
trap 'rm -f "$TMP/mac.p12" "$TMP/mac.pw" "$TMP/notary.p8" "$TMP/notary.json"' EXIT
NOTARIZE=0
if [ -n "${MAC_NOTARY_KEY_P8_B64:-}" ]; then
  printf %s "$MAC_NOTARY_KEY_P8_B64" | base64 -d > "$TMP/notary.p8"
  "$R" encode-app-store-connect-api-key -o "$TMP/notary.json" "${MAC_NOTARY_ISSUER:?}" "${MAC_NOTARY_KEY_ID:?}" "$TMP/notary.p8" >/dev/null
  NOTARIZE=1
fi

for app in "$@"; do
  # Electron needs the JIT entitlements on the main binary and on each helper app (scoped by path)
  scoped=(--entitlements-xml-file "$ENT")
  while IFS= read -r h; do
    scoped+=(--entitlements-xml-file "${h#"$app"/}:$ENT")
  done < <(find "$app/Contents/Frameworks" -maxdepth 1 -name '*.app' | sort)
  "$R" sign --p12-file "$TMP/mac.p12" --p12-password-file "$TMP/mac.pw" \
    --code-signature-flags runtime "${scoped[@]}" "$app"
  echo "signed $(basename "$(dirname "$app")")/$(basename "$app")"
  if [ "$NOTARIZE" = 1 ]; then
    "$R" notary-submit --api-key-file "$TMP/notary.json" --staple "$app"
    echo "notarized and stapled"
  else
    echo "no notary key: signed only, not notarized"
  fi
done
