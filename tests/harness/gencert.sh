#!/bin/sh
# Throwaway CA and server certificate for the echo target.
set -e
cd /out
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=pst test CA" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" \
  -keyout ca.key -out ca.crt 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj "/CN=api.ipify.org" -keyout server.key -out server.csr 2>/dev/null
cat > ext <<'X'
basicConstraints=CA:FALSE
keyUsage=digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
authorityKeyIdentifier=keyid
subjectAltName=DNS:api.ipify.org,DNS:example.com,DNS:echo.test
X
openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 30 -extfile ext -out server.crt 2>/dev/null
chmod 644 ./*
