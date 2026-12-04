#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Run in the native HarmonyOS PC Terminal, with Developer Mode already enabled.
# No sudo, device connections, permission grants, uninstall, data reset or retries.
set -eu
umask 077

for barley_tool in bm curl openssl mktemp; do
  if ! command -v "$barley_tool" >/dev/null 2>&1; then
    printf 'STOP: %s is unavailable. Use the native HarmonyOS Terminal. No installation attempted.\n' "$barley_tool" >&2
    exit 1
  fi
done
if [ -z "${HOME:-}" ] || [ ! -d "$HOME" ]; then
  printf 'STOP: no usable native Terminal home. No installation attempted.\n' >&2
  exit 1
fi

barley_stage=$(mktemp -d "$HOME/.barleyboard-0.0.4.XXXXXX")
barley_hap="$barley_stage/barleyboard-0.0.4.hap"
barley_expected=44ead10e2e1ce1db2d2a44d98618f2330fb0c285b8537cc40062c4a5721e3ff2
printf 'Downloading the signed native Barleyboard 0.0.4 HAP...\n'
if ! curl --fail --location --proto '=https' --proto-redir '=https' --connect-timeout 20 --max-time 120 \
  --output "$barley_hap" \
  'https://github.com/helloluis/barleyboard/releases/download/v0.0.4/barleyboard-0.0.4.hap'; then
  printf 'STOP: download failed. No installation attempted. Staging retained: %s\n' "$barley_stage" >&2
  exit 1
fi
barley_digest=$(openssl dgst -sha256 "$barley_hap")
barley_actual=${barley_digest##* }
if [ "$barley_actual" != "$barley_expected" ]; then
  printf 'STOP: SHA-256 mismatch. No installation attempted. Staging retained: %s\n' "$barley_stage" >&2
  exit 1
fi

printf 'SHA-256 verified. Asking native Bundle Manager to update Barleyboard in place.\n'
barley_status=0
barley_result=$(bm install -r -p "$barley_hap" 2>&1) || barley_status=$?
printf '%s\n' "$barley_result"
case "$barley_result" in
  *'install bundle successfully.'*)
    if [ "$barley_status" -eq 0 ]; then
      rm -f "$barley_hap"
      rmdir "$barley_stage"
      printf 'Bundle Manager reported success. Open Barleyboard and check version 0.0.4, then test typing.\n'
      exit 0
    fi
    ;;
esac
printf 'STOP: installation not confirmed. Keep the existing keyboard; do not uninstall or retry blindly.\nStaging retained: %s\nReport the exact Bundle Manager error above.\n' "$barley_stage" >&2
exit 1
