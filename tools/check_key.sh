#!/usr/bin/env bash
# Stops a release early when a signing secret is missing, a placeholder or does not fit the others.
# Reads KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS and KEY_PASSWORD. Prints no values.
set -euo pipefail
fail() { echo "::error::$1"; exit 1; }
for var in KEYSTORE_BASE64 KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  [ -n "${!var:-}" ] || fail "The secret RELEASE_$var is not set"
done
# The bundle build takes only one password.
[ "$KEYSTORE_PASSWORD" = "$KEY_PASSWORD" ] || fail "RELEASE_KEY_PASSWORD must equal RELEASE_KEYSTORE_PASSWORD"
ks=$(mktemp)
trap 'rm -f "$ks"' EXIT
base64 -d <<< "$KEYSTORE_BASE64" > "$ks" 2> /dev/null || fail "RELEASE_KEYSTORE_BASE64 is not base64 text"
export KEYSTORE_PASSWORD
keytool -list -keystore "$ks" -storepass:env KEYSTORE_PASSWORD > /dev/null 2>&1 \
  || fail "RELEASE_KEYSTORE_BASE64 is not a keystore, or RELEASE_KEYSTORE_PASSWORD is wrong"
keytool -list -keystore "$ks" -storepass:env KEYSTORE_PASSWORD -alias "$KEY_ALIAS" > /dev/null 2>&1 \
  || fail "The keystore has no key with the alias in RELEASE_KEY_ALIAS"
echo "Release key ok"
