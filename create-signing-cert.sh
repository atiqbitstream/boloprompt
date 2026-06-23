#!/bin/bash
# One-time setup: create a stable self-signed code-signing identity named
# "Bolo Code Signing" so the app keeps a constant identity across rebuilds
# (otherwise macOS forgets Accessibility/Mic permissions on every rebuild).
# Safe to re-run; it recreates the identity. Already run once on this machine.
set -euo pipefail

NAME="Bolo Code Signing"
TMP="$(mktemp -d)"
CNF="$TMP/openssl.cnf"

cat > "$CNF" <<'EOF'
[req]
distinguished_name = dn
x509_extensions = v3
prompt = no
[dn]
CN = Bolo Code Signing
[v3]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF

echo "▶ Generating key + self-signed code-signing cert…"
openssl req -x509 -newkey rsa:2048 -keyout "$TMP/key.pem" -out "$TMP/cert.pem" \
    -days 7300 -nodes -config "$CNF" >/dev/null 2>&1

# Use macOS LibreSSL for a Security-framework-compatible PKCS#12 bundle.
/usr/bin/openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -out "$TMP/bolo.p12" -passout pass:bolo -name "$NAME" >/dev/null 2>&1

echo "▶ Importing into login keychain…"
security import "$TMP/bolo.p12" -k ~/Library/Keychains/login.keychain-db \
    -P bolo -T /usr/bin/codesign -A

echo "▶ Trusting for code signing (may prompt for your login password)…"
security add-trusted-cert -p codeSign -k ~/Library/Keychains/login.keychain-db "$TMP/cert.pem" || true

rm -rf "$TMP"
echo "✅ Done. Identities:"
security find-identity -v -p codesigning
