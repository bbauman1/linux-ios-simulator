#!/bin/bash
# Makes the certificates the tests use. They are throwaway: the only key kept is the one in identity.p12, for a name that does not exist.
set -euo pipefail
cd "$(dirname "$0")/Fixtures"; work=$(mktemp -d); trap 'rm -r "$work"' EXIT
openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -subj "/CN=Test Root" -keyout "$work/root.key" -out "$work/root.pem"
openssl req -newkey rsa:2048 -nodes -subj "/O=Tests/CN=test.example" -keyout "$work/leaf.key" -out "$work/leaf.csr"
printf 'subjectAltName=DNS:test.example\nextendedKeyUsage=serverAuth\n' > "$work/ext"
openssl x509 -req -in "$work/leaf.csr" -CA "$work/root.pem" -CAkey "$work/root.key" -days 7299 -extfile "$work/ext" -out "$work/leaf.pem"
openssl x509 -in "$work/root.pem" -outform der -out root.der
openssl x509 -in "$work/leaf.pem" -outform der -out leaf.der
openssl pkcs12 -export -in "$work/leaf.pem" -inkey "$work/leaf.key" -passout pass:test -out identity.p12
