#!/usr/bin/env bash
# Lab certificate authority for the AFTER state (Sprint 5).
# Creates one root CA and two server certificates, all kept in secrets/ (gitignored):
#   lab-server : sso.pfa.lab, rh.pfa.lab   (served by the server VM 10.10.20.10)
#   lab-gateway: finance.pfa.lab           (served by the cloud gateway 10.20.1.10)
# Idempotent: existing files are reused, so re-running never invalidates the client's trust.
# Usage:  bash local/ca/make-ca.sh
set -euo pipefail
export MSYS2_ARG_CONV_EXCL='/C='   # keep Git Bash from rewriting only the /C=.../CN=... subject
root="$(cd "$(dirname "$0")/../.." && pwd)"
ca="$root/secrets/ca"
mkdir -p "$ca"

# --- Root CA (created once) ---
if [ ! -f "$ca/lab-ca.crt" ]; then
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$ca/lab-ca.key"
  openssl req -x509 -new -key "$ca/lab-ca.key" -sha256 -days 1825 \
    -subj "/C=MA/O=PFA Lab/CN=PFA Lab Root CA" \
    -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
    -addext "keyUsage=critical,keyCertSign,cRLSign" \
    -out "$ca/lab-ca.crt"
  echo "created lab root CA"
fi

# --- A server certificate signed by the CA ---
server_cert() { # name  "SAN,SAN,..."
  local name="$1" sans="$2"
  [ -f "$ca/$name.crt" ] && { echo "$name: already present"; return; }
  local ext; ext="$(mktemp)"
  {
    echo "basicConstraints=CA:FALSE"
    echo "keyUsage=critical,digitalSignature,keyEncipherment"
    echo "extendedKeyUsage=serverAuth"
    echo "subjectAltName=$sans"
  } > "$ext"
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$ca/$name.key"
  openssl req -new -key "$ca/$name.key" -subj "/C=MA/O=PFA Lab/CN=${name#lab-}.pfa.lab" \
    | openssl x509 -req -CA "$ca/lab-ca.crt" -CAkey "$ca/lab-ca.key" -CAcreateserial \
        -sha256 -days 825 -extfile "$ext" -out "$ca/$name.crt"
  cat "$ca/$name.crt" "$ca/lab-ca.crt" > "$ca/$name.fullchain.crt"  # server sends chain
  rm -f "$ext"
  echo "created $name"
}

server_cert lab-server  "DNS:sso.pfa.lab,DNS:rh.pfa.lab,IP:10.10.20.10"
server_cert lab-gateway "DNS:finance.pfa.lab,IP:10.20.1.10"

echo
echo "CA and certificates are in $ca"
echo "Install $ca/lab-ca.crt in the client's trust store (and the browser) so HTTPS is trusted."
