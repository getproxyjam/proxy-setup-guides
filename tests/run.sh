#!/bin/sh
# Run the guide tests against a throwaway authenticated proxy. Needs Docker and network access
# (apt, pip, npm and git cases reach the real registries, only through the test proxy).
#   tests/run.sh              all cases
#   tests/run.sh go php       selected cases
#   KEEP=1 tests/run.sh ...   leave the containers up afterwards
#   LATEST=1 tests/run.sh     newest libraries and tools instead of the "Tested on" pins (see README.md)
#   PST_PREFIX=x tests/run.sh other name for containers, networks and images, so two runs do not collide
# All credentials are fake and exist only inside the throwaway containers.
set -eu
ROOT=$(cd "$(dirname "$0")" && pwd)
GEN="$ROOT/.gen"
RESULTS="$ROOT/results"
P=${PST_PREFIX:-pst}
export LATEST=${LATEST:-0}
if [ "$LATEST" = 1 ]; then
  NODE=node:current-trixie-slim PYTHON=python:3-slim DEBIAN=debian:stable-slim GO=golang:latest
  JDK=eclipse-temurin:latest PHP=php:cli N8N=docker.n8n.io/n8nio/n8n:latest
  FRESH="--pull --no-cache" VERSIONS="$RESULTS/versions-latest.txt"
else
  NODE=node:26.15.1-trixie-slim PYTHON=python:3.14.11-slim DEBIAN=debian:trixie-slim GO=golang:1.27.5
  JDK=eclipse-temurin:25-jdk PHP=php:8.5.14-cli N8N=docker.n8n.io/n8nio/n8n:3.7.4
  FRESH="" VERSIONS="$RESULTS/versions.txt"
fi
# these tags only move with patch releases; a new major needs a change to the case or the guide
JDK21=eclipse-temurin:21-jdk DOTNET=mcr.microsoft.com/dotnet/sdk:10.0 DIND=docker:29-dind
ALL="curl httpx aiohttp go java java21 csharp php apt pip npm node-fetch embedding embedding-node agents git python-basics etl browsers n8n report-axios report-python report-wget report-curl guide-curl guide-wget guide-requests-pool guide-python-proxy guide-scrapy guide-ai-scraping guide-opensource guide-opensource-browser guide-axios proxychains iptables-transparent docker-proxy docker-env-precedence-go mitmproxy linux-desktop browser-proxy-behaviour"
CASES=${*:-$ALL}

image_for() {
  case "$1" in
    curl|git|report-wget|report-curl|guide-curl|guide-wget|proxychains|iptables-transparent|linux-desktop) echo "$P-tools" ;;
    httpx|aiohttp|embedding|agents|python-basics|report-python|etl|guide-requests-pool|guide-python-proxy|guide-scrapy|guide-ai-scraping|guide-opensource|mitmproxy) echo "$P-python" ;;
    go|docker-env-precedence-go) echo "$GO" ;;
    docker-proxy) echo "$DIND" ;;
    java) echo "$JDK" ;;
    java21) echo "$JDK21" ;;
    csharp) echo "$DOTNET" ;;
    php) echo "$PHP" ;;
    apt) echo "$DEBIAN" ;;
    pip) echo "$PYTHON" ;;
    npm|node-fetch|embedding-node|report-axios|guide-axios) echo "$P-node" ;;
    browsers|browser-proxy-behaviour|guide-opensource-browser) echo "$P-browser" ;;
    n8n) echo "$N8N" ;;
    *) echo "unknown case: $1" >&2; return 1 ;;
  esac
}

teardown() {
  docker rm -f "$P-proxy" "$P-echo" "$P-sshgit" >/dev/null 2>&1 || true
  docker network rm "$P-clients" "$P-targets" "$P-egress" >/dev/null 2>&1 || true
}
cleanup() { [ "${KEEP:-0}" = 1 ] || teardown; }
for c in $CASES; do image_for "$c" >/dev/null; done
teardown
trap cleanup EXIT INT TERM

rm -rf "$GEN"; mkdir -p "$GEN/certs" "$GEN/code" "$GEN/key" "$RESULTS"
rm -f "$RESULTS"/*.first.log
python3 -I "$ROOT/extract.py" "$ROOT/../src/content/docs/proxy-setup" "$GEN/code"

for h in proxy echo sshgit; do docker build -q -f "$ROOT/harness/$h.Dockerfile" -t "$P-$h" "$ROOT/harness" >/dev/null; done
for i in python node tools browser; do
  case $i in python) base=$PYTHON ;; tools) base=$DEBIAN ;; *) base=$NODE ;; esac
  # $FRESH is deliberately unquoted: empty or two flags
  docker build -q $FRESH --build-arg BASE="$base" --build-arg LATEST="$LATEST" \
    -f "$ROOT/images/$i.Dockerfile" -t "$P-$i" "$ROOT/images" >/dev/null
done
docker run --rm -v "$GEN/certs:/out" -v "$ROOT/harness/gencert.sh:/gencert.sh:ro" python:3.14.11-slim sh /gencert.sh
docker run --rm -v "$GEN/key:/out" "$P-tools" ssh-keygen -q -t ed25519 -N "" -f /out/id

# clients and targets are internal: a client can reach the outside world only through the proxy.
docker network create --internal "$P-clients" >/dev/null
docker network create --internal "$P-targets" >/dev/null
docker network create "$P-egress" >/dev/null
docker run -d --name "$P-echo" --network "$P-targets" \
  --network-alias api.ipify.org --network-alias example.com --network-alias echo.test \
  -v "$GEN/certs:/certs:ro" "$P-echo" >/dev/null
docker run -d --name "$P-sshgit" --network "$P-targets" --network-alias git.test -v "$GEN/key:/key:ro" "$P-sshgit" >/dev/null
# squid allocates per file descriptor, and some Linux hosts give containers about a billion
docker create --name "$P-proxy" --ulimit nofile=65536:65536 --network "$P-egress" "$P-proxy" >/dev/null
docker network connect --alias proxy.example.com "$P-clients" "$P-proxy"
docker network connect "$P-targets" "$P-proxy"
docker start "$P-proxy" >/dev/null
# A second leg for the echo target, used only where a guide compares direct and proxied addresses.
docker network connect "$P-clients" "$P-echo"
n=0
until docker exec "$P-proxy" bash -c ': </dev/tcp/127.0.0.1/8080 && : </dev/tcp/127.0.0.1/1080' 2>/dev/null; do
  n=$((n+1)); [ "$n" -lt 30 ] || { echo "proxy did not start" >&2; docker logs "$P-proxy" >&2; exit 1; }
  sleep 1
done
sleep 2
ECHO_DIRECT_IP=$(docker inspect -f "{{(index .NetworkSettings.Networks \"$P-clients\").IPAddress}}" "$P-echo")
# The address a target sees when a request came through the proxy.
PROXY_IP=$(docker inspect -f "{{(index .NetworkSettings.Networks \"$P-targets\").IPAddress}}" "$P-proxy")

status=0
for c in $CASES; do
  img=$(image_for "$c")
  echo "== $c ($img)"
  entry="" shell=bash
  # these images have no bash; --entrypoint=sh runs the case
  case "$c" in n8n|docker-proxy) shell="" ;; esac
  [ "$c" = n8n ] && entry="--entrypoint=sh"
  case "$c" in
    browsers|browser-proxy-behaviour|guide-opensource-browser) entry="--shm-size=1g" ;;
    # these two need their own network stack or daemon; everything they change stays inside the container
    iptables-transparent) entry="--privileged" ;;
    docker-proxy) entry="--privileged --entrypoint=sh -e DOCKER_TLS_CERTDIR=" ;;
  esac
  case "$img" in "$P"-*) ;; *) [ "$LATEST" != 1 ] || docker pull -q "$img" >/dev/null || echo "   pull failed, using the local image" ;; esac
  run_case() {
    docker run --rm $entry --network "$P-clients" -e LATEST -e PROXY_IP="$PROXY_IP" -e ECHO_DIRECT_IP="$ECHO_DIRECT_IP" \
      -v "$ROOT/cases:/cases:ro" -v "$GEN/code:/code:ro" -v "$GEN/certs:/certs:ro" -v "$GEN/key:/key:ro" \
      "$img" $shell "/cases/$c.sh" > "$RESULTS/$c.log" 2>&1
  }
  if run_case; then
    echo "   ok"
  # one retry: the cases reach real registries, and a network blip should not open an issue
  elif mv "$RESULTS/$c.log" "$RESULTS/$c.first.log" && run_case; then
    echo "   ok on retry, first attempt in tests/results/$c.first.log"
  else
    echo "   FAILED, see tests/results/$c.log"; status=1
    grep '^FAIL' "$RESULTS/$c.log" || tail -5 "$RESULTS/$c.log"
  fi
done

{ docker logs "$P-proxy"; docker exec "$P-proxy" cat /var/log/squid/access.log; } > "$RESULTS/proxy-server.log" 2>&1 || true
docker logs "$P-echo" > "$RESULTS/echo-server.log" 2>&1

# build bases are not kept in the local image store; fetch them so their digests can be recorded
for img in "$NODE" debian:bookworm-slim; do docker pull -q "$img" >/dev/null || true; done

{
  echo "Run date: $(date -u +%Y-%m-%d)"
  echo "Docker: $(docker version --format '{{.Server.Version}} {{.Server.Arch}}')"
  echo
  echo "image | id or repo digest"
  for img in "$GO" "$JDK" "$JDK21" "$DOTNET" "$DIND" "$PHP" "$DEBIAN" "$PYTHON" "$NODE" debian:bookworm-slim "$N8N"; do
    echo "$img | $(docker image inspect -f '{{if .RepoDigests}}{{index .RepoDigests 0}}{{else}}{{.Id}}{{end}}' "$img" 2>/dev/null || echo 'not pulled')"
  done
  echo
  docker run --rm "$P-proxy" sh -c 'squid -v | head -1; danted -v 2>&1 | head -1'
  echo
  cat "$RESULTS"/*.log | grep '^VERSION ' | sort -u || true
} > "$VERSIONS"
exit $status
