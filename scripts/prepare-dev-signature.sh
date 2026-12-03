#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"
env_file="$repo_root/.env"
keystore="$repo_root/storage/quittances-signing/darloc-dev.p12"
if [[ ! -f "$env_file" ]]; then
  printf 'Fichier .env absent. Copiez .env.example vers .env, puis relancez ce script.\n' >&2
  exit 2
fi
alias="$(sed -n 's/^QUITTANCES_SIGNATURE_ALIAS=//p' "$env_file" | tail -n 1)"
password="$(sed -n 's/^QUITTANCES_SIGNATURE_PASSWORD=//p' "$env_file" | tail -n 1)"
alias="${alias:-darloc-dev}"
if ! command -v keytool >/dev/null 2>&1 || ! command -v openssl >/dev/null 2>&1; then
  printf 'Ce script requiert keytool et openssl.\n' >&2
  exit 2
fi

umask 077
mkdir -p "$(dirname "$keystore")"
chmod 700 "$(dirname "$keystore")"

if [[ -e "$keystore" && -z "$password" ]]; then
  printf 'Le certificat existe déjà; définissez QUITTANCES_SIGNATURE_PASSWORD dans .env avant de le réutiliser.\n' >&2
  exit 2
fi
if [[ ! -e "$keystore" && -z "$password" ]]; then
  password="$(openssl rand -hex 32)"
fi
export QUITTANCES_SIGNATURE_PASSWORD="$password"

if [[ ! -e "$keystore" ]]; then
  keytool -genkeypair -noprompt -alias "$alias" -keyalg RSA -keysize 2048 \
    -validity 3650 -storetype PKCS12 -keystore "$keystore" \
    -storepass:env QUITTANCES_SIGNATURE_PASSWORD \
    -keypass:env QUITTANCES_SIGNATURE_PASSWORD \
    -dname 'CN=Gestion Locative Development, OU=Local Tests' \
    -ext KU=digitalSignature >/dev/null 2>&1
fi
# The Quittances image runs as uid 10001, so Docker's bind-mounted development
# key must be readable by that process. This key is generated locally and never
# committed; do not use this development certificate for production signing.
chmod 755 "$(dirname "$keystore")"
chmod 644 "$keystore"

certificate="$(mktemp)"
trap 'rm -f "$certificate"' EXIT
keytool -exportcert -noprompt -alias "$alias" -keystore "$keystore" \
  -storepass:env QUITTANCES_SIGNATURE_PASSWORD -file "$certificate" >/dev/null 2>&1
fingerprint="$(openssl dgst -sha256 "$certificate" | awk '{print $NF}')"

upsert_env() {
  local key=$1 value=$2 temporary="$env_file.tmp.$$"
  awk -F= -v key="$key" -v value="$value" '
    BEGIN { updated = 0 }
    $1 == key {
      if (!updated) print key "=" value
      updated = 1
      next
    }
    { print }
    END { if (!updated) print key "=" value }
  ' "$env_file" > "$temporary"
  chmod 600 "$temporary"
  mv "$temporary" "$env_file"
}

upsert_env QUITTANCES_EMISSION_REELLE_ACTIVE true
upsert_env QUITTANCES_SIGNATURE_PATH ./storage/quittances-signing/darloc-dev.p12
upsert_env QUITTANCES_SIGNATURE_ALIAS "$alias"
upsert_env QUITTANCES_SIGNATURE_PASSWORD "$password"
upsert_env QUITTANCES_SIGNATURE_CERT_SHA256 "$fingerprint"
upsert_env DARLOC_MAILPIT_ACTIF true
upsert_env DARLOC_MAILPIT_INTEGRATION_REELLE true

printf 'Certificat local créé/vérifié; paramètres ajoutés au .env ignoré par Git.\n'
