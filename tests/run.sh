#!/bin/sh
# Run the guide tests against a throwaway authenticated proxy. Needs Docker and network access
# (apt, pip, npm and git cases reach the real registries, only through the test proxy).
#   tests/run.sh              all cases
#   tests/run.sh go php       selected cases
#   KEEP=1 tests/run.sh ...   leave the containers up afterwards
# All credentials are fake and exist only inside the throwaway containers.
set -eu
ROOT=$(cd "$(dirname "$0")" && pwd)
GEN="$ROOT/.gen"
RESULTS="$ROOT/results"
ALL="curl httpx aiohttp go java java21 csharp php apt pip npm node-fetch embedding embedding-node agents git python-basics etl browsers n8n report-axios report-python report-wget report-curl"
CASES=${*:-$ALL}

image_for() {
  case "$1" in
    curl|git|report-wget|report-curl) echo pst-tools ;;
    httpx|aiohttp|embedding|agents|python-basics|report-python|etl) echo pst-python ;;
    go) echo golang:1.27.5 ;;
    java) echo eclipse-temurin:25-jdk ;;
    java21) echo eclipse-temurin:21-jdk ;;
    csharp) echo mcr.microsoft.com/dotnet/sdk:10.0 ;;
    php) echo php:8.5.14-cli ;;
    apt) echo debian:trixie-slim ;;
    pip) echo python:3.14.11-slim ;;
    npm|node-fetch|embedding-node|report-axios) echo pst-node ;;
    browsers) echo pst-browser ;;
    n8n) echo docker.n8n.io/n8nio/n8n:3.7.4 ;;
    *) echo "unknown case: $1" >&2; return 1 ;;
  esac
}

teardown() {
  docker rm -f pst-proxy pst-echo pst-sshgit >/dev/null 2>&1 || true
  docker network rm pst-clients pst-targets pst-egress >/dev/null 2>&1 || true
}
cleanup() { [ "${KEEP:-0}" = 1 ] || teardown; }
teardown
trap cleanup EXIT INT TERM

rm -rf "$GEN"; mkdir -p "$GEN/certs" "$GEN/code" "$GEN/key" "$RESULTS"
python3 -I "$ROOT/extract.py" "$ROOT/../src/content/docs/proxy-setup" "$GEN/code"

for h in proxy echo sshgit; do docker build -q -f "$ROOT/harness/$h.Dockerfile" -t "pst-$h" "$ROOT/harness" >/dev/null; done
for i in python node tools browser; do docker build -q -f "$ROOT/images/$i.Dockerfile" -t "pst-$i" "$ROOT/images" >/dev/null; done
docker run --rm -v "$GEN/certs:/out" -v "$ROOT/harness/gencert.sh:/gencert.sh:ro" python:3.14.11-slim sh /gencert.sh
docker run --rm -v "$GEN/key:/out" pst-tools ssh-keygen -q -t ed25519 -N "" -f /out/id

# clients and targets are internal: a client can reach the outside world only through the proxy.
docker network create --internal pst-clients >/dev/null
docker network create --internal pst-targets >/dev/null
docker network create pst-egress >/dev/null
docker run -d --name pst-echo --network pst-targets \
  --network-alias api.ipify.org --network-alias example.com --network-alias echo.test \
  -v "$GEN/certs:/certs:ro" pst-echo >/dev/null
docker run -d --name pst-sshgit --network pst-targets --network-alias git.test -v "$GEN/key:/key:ro" pst-sshgit >/dev/null
docker create --name pst-proxy --network pst-egress pst-proxy >/dev/null
docker network connect --alias proxy.example.com pst-clients pst-proxy
docker network connect pst-targets pst-proxy
docker start pst-proxy >/dev/null
# A second leg for the echo target, used only where a guide compares direct and proxied addresses.
docker network connect pst-clients pst-echo
sleep 3
ECHO_DIRECT_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "pst-clients").IPAddress}}' pst-echo)
# The address a target sees when a request came through the proxy.
PROXY_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "pst-targets").IPAddress}}' pst-proxy)

status=0
for c in $CASES; do
  img=$(image_for "$c")
  echo "== $c ($img)"
  entry=""
  [ "$c" = n8n ] && entry="--entrypoint=sh"
  if docker run --rm $entry --network pst-clients -e PROXY_IP="$PROXY_IP" -e ECHO_DIRECT_IP="$ECHO_DIRECT_IP" \
      -v "$ROOT/cases:/cases:ro" -v "$GEN/code:/code:ro" -v "$GEN/certs:/certs:ro" -v "$GEN/key:/key:ro" \
      "$img" $( [ "$c" = n8n ] && echo "/cases/n8n.sh" || echo "bash /cases/$c.sh" ) > "$RESULTS/$c.log" 2>&1; then
    echo "   ok"
  else
    echo "   FAILED, see tests/results/$c.log"; status=1
    grep '^FAIL' "$RESULTS/$c.log" || tail -5 "$RESULTS/$c.log"
  fi
done

{ docker logs pst-proxy; docker exec pst-proxy cat /var/log/squid/access.log; } > "$RESULTS/proxy-server.log" 2>&1 || true
docker logs pst-echo > "$RESULTS/echo-server.log" 2>&1

# build bases are not kept in the local image store; fetch them so their digests can be recorded
for img in node:26.15.1-trixie-slim debian:bookworm-slim; do docker pull -q "$img" >/dev/null; done

{
  echo "Run date: $(date -u +%Y-%m-%d)"
  echo "Docker: $(docker version --format '{{.Server.Version}} {{.Server.Arch}}')"
  echo
  echo "image | id or repo digest"
  for img in golang:1.27.5 eclipse-temurin:25-jdk eclipse-temurin:21-jdk mcr.microsoft.com/dotnet/sdk:10.0 php:8.5.14-cli debian:trixie-slim \
             python:3.14.11-slim node:26.15.1-trixie-slim debian:bookworm-slim docker.n8n.io/n8nio/n8n:3.7.4; do
    echo "$img | $(docker image inspect -f '{{if .RepoDigests}}{{index .RepoDigests 0}}{{else}}{{.Id}}{{end}}' "$img" 2>/dev/null || echo 'not pulled')"
  done
  echo
  docker run --rm pst-proxy sh -c 'squid -v | head -1; danted -v 2>&1 | head -1'
  echo
  cat "$RESULTS"/*.log | grep '^VERSION ' | sort -u
} > "$RESULTS/versions.txt"
exit $status
