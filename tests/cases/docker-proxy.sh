# Docker proxy guide, inside docker:dind. Needs `docker run --privileged --entrypoint sh`.
# The inner daemon has no route to the internet except through the test proxy.
. /cases/lib.sh
G=/code/docker-daemon-container-proxy-setup
D=/etc/docker/daemon.json; mkdir -p /etc/docker ~/.docker
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
start() { # start [VAR=value...]: the guide's `systemctl restart docker`
  [ ! -f /var/run/docker.pid ] || { kill "$(cat /var/run/docker.pid)"; while [ -f /var/run/docker.pid ]; do sleep 1; done; }
  env "$@" dockerd >/tmp/dockerd.log 2>&1 &
  n=0; until docker info >/dev/null 2>&1; do n=$((n+1)); [ $n -lt 40 ] || { echo "dockerd did not start"; tail -5 /tmp/dockerd.log; return 1; }; sleep 1; done; }
# the guide's URLs, by address: containers inside dind do not see the outer DNS alias
byip() { sed "s/proxy\.example\.com/$PIP/g" "$1"; }
pull() { echo "timeout 80 docker pull -q $1 2>&1"; }

# ---- scope 1
start
echo "VERSION $(dockerd --version), compose $(docker compose version --short), buildx $(docker buildx version | awk '{print $2}')"
expect "no proxy anywhere: pull fails" "Error|error" "$(pull alpine:latest)"
expect "line 23: proxy exported in the shell does not help docker pull" "Error|error" "HTTP_PROXY=http://user:pass@proxy.example.com:8080 HTTPS_PROXY=http://user:pass@proxy.example.com:8080 $(pull alpine:latest)"
cp $G/json-1.txt $D; chmod 600 $D; start
expect "daemon.json block + block 1 docker info" "proxy\.example\.com:8080 \|.*proxy\.example\.com:8080 \| localhost" "$(sed -n 2p $G/bash-1.txt)"
show "docker info output (are credentials masked?)" "$(sed -n 2p $G/bash-1.txt)"
expect "daemon.json proxies: pull works" "alpine:latest" "$(pull alpine:latest)"
printf '{"proxies":{"httpProxy":"http://user:pass@proxy.example.com:8080","httpsProxy":"http://user:pass@proxy.example.com:8080"}}' > $D
start || true
expect "line 33: camelCase keys in daemon.json stop dockerd" "don't match any configuration option: .*httpProxy" "cat /tmp/dockerd.log" 
P=http://user:pass@proxy.example.com:8080
cp $G/json-1.txt $D; start HTTP_PROXY=http://proxy.example.com:8081 HTTPS_PROXY=http://proxy.example.com:8081
docker rmi -f alpine >/dev/null 2>&1
expect "line 58: daemon.json wins over service environment variables" "alpine:latest" "$(pull alpine:latest)"
rm $D; start HTTP_PROXY=$P HTTPS_PROXY=$P; docker rmi -f alpine >/dev/null 2>&1
expect "service environment variables alone (what a drop-in sets)" "alpine:latest" "$(pull alpine:latest)"
cp $G/json-1.txt $D; start
for i in curlimages/curl:latest debian:trixie-slim busybox:latest; do docker pull -q $i; done

# ---- scope 2
mkdir -p /tmp/b && cd /tmp/b
cat > Dockerfile <<'X'
FROM debian:trixie-slim
RUN env | grep -i _proxy | sed 's/=.*//' | sort | tr '\n' ' '; echo; apt-get -o Acquire::Retries=0 update 2>&1 | tail -4; ls /var/lib/apt/lists/ | grep -q Packages && echo APT-OK || echo APT-FAILED
X
printf 'FROM alpine\nRUN apk update 2>&1 | tail -3; apk update >/dev/null 2>&1 && echo APK-OK || echo APK-FAILED\n' > Dockerfile.apk
printf 'FROM curlimages/curl\nRUN curl -sS -m 20 http://deb.debian.org/debian/ >/dev/null && echo CURL-HTTP-OK || echo CURL-HTTP-FAILED; curl -sS -m 20 https://deb.debian.org/debian/ >/dev/null && echo CURL-HTTPS-OK || echo CURL-HTTPS-FAILED\n' > Dockerfile.curl
printf 'FROM alpine\nRUN wget -q -T 20 -O /dev/null http://deb.debian.org/debian/ && echo WGET-OK || echo WGET-FAILED\n' > Dockerfile.wget
B=$(byip $G/bash-2.txt)
build() { eval "$(printf '%s' "$B" | sed "s/-t my-service:latest \./--progress=plain --no-cache -f $1 -t my-service:latest ./")" 2>&1 | grep -E 'APT-|APK-|CURL-|WGET-|_PROXY|_proxy|Err|ERROR' | grep -v ' RUN ' ; }
for f in Dockerfile Dockerfile.apk Dockerfile.curl Dockerfile.wget; do echo "### block 2 as written, $f"; build $f | tee /tmp/$f.out; done
expect "block 2 as written: BuildKit exports both cases to RUN" "HTTPS_PROXY HTTP_PROXY NO_PROXY http_proxy https_proxy no_proxy" "docker build --progress=plain --no-cache -f Dockerfile $(printf '%s' "$B" | sed -n 's/.*\(--build-arg [A-Z_]*="[^"]*"\).*/\1/p' | tr '\n' ' ') . 2>&1"
for f in Dockerfile Dockerfile.apk Dockerfile.curl Dockerfile.wget; do
  case $f in *apk) t=APK ;; *curl) t=CURL-HTTP ;; *wget) t=WGET ;; *) t=APT ;; esac
  expect "block 2 as written, $t" "$t-OK" "cat /tmp/$f.out"
done
build Dockerfile >/dev/null
expect "line 68: build args are not in image Env (block: docker inspect)" "^0$" "$(cat $G/bash-3.txt) | grep -ci proxy"
expect "line 68: build args are not in docker history" "^0$" "docker history --no-trunc my-service:latest | grep -c 'user:pass'"
printf 'FROM alpine\nRUN env | grep -i "^all_proxy\\|^ftp_proxy" | sort | tr "\\n" " "\n' > Dockerfile.all
expect "line 68: ALL_PROXY and FTP_PROXY are predefined too" "ALL_PROXY=x FTP_PROXY=y all_proxy=x ftp_proxy=y" "docker build --progress=plain --no-cache -f Dockerfile.all --build-arg ALL_PROXY=x --build-arg ftp_proxy=y . 2>&1"

# ---- scope 3: per container
R=$(byip $G/bash-4.txt | sed 's/curl:latest -sS/curl:latest -sS -k/')
expect "block 3: docker run --env" "^$PROXY_IP" "$R"

# ---- compose: sibling service names
cat > compose.yaml <<X
services:
  api:
    image: busybox:latest
    command: sh -c 'echo API-OK > /tmp/index.html; httpd -f -p 3000 -h /tmp'
  worker:
    image: curlimages/curl:latest
    command: sleep 600
    environment:
      - http_proxy=http://user:pass@$PIP:8080
      - HTTP_PROXY=http://user:pass@$PIP:8080
X
docker compose -p t up -d >/dev/null 2>&1; sleep 3
W="docker compose -p t exec -T"
expect "line 133: sibling name without NO_PROXY returns 502 or 503 from the proxy" "^50[23]$" "$W worker curl -sS -m 30 -o /dev/null -w '%{http_code}' http://api:3000/"
expect "line 133: with no_proxy it is direct" "API-OK" "$W -e no_proxy=localhost,127.0.0.1,api worker curl -sS -m 20 http://api:3000/"
expect "line 88: NO_PROXY uppercase alone also works for curl" "API-OK" "$W -e NO_PROXY=api worker curl -sS -m 20 http://api:3000/"
docker compose -p t down >/dev/null 2>&1

# ---- client config.json
docker run -d --name before busybox sleep 600 >/dev/null
byip $G/json-2.txt > ~/.docker/config.json
show "container env from config.json" "docker run --rm busybox env | grep -i proxy"
expect "line 31: upper and lower case variables in a new container" "^6$" "docker run --rm busybox env | grep -ciE '^(http|https|no)_proxy='"
expect "line 121: already running container is unchanged" "^0$" "docker exec before env | grep -ci proxy"
docker run -d --name after busybox sleep 600 >/dev/null
expect "line 122: cleartext in docker inspect" "user:pass@" "docker inspect -f '{{json .Config.Env}}' after"
expect "line 122: survives docker commit" "user:pass@" "docker commit after kept >/dev/null && docker inspect -f '{{json .Config.Env}}' kept"
for f in Dockerfile Dockerfile.curl; do docker build --progress=plain --no-cache -f $f -t cfg . 2>&1 | grep -E 'APT-|CURL-' | grep -v ' RUN ' | tee /tmp/$f.cfg; done
expect "config.json applies to builds, both cases (apt works with no --build-arg)" "APT-OK" "cat /tmp/Dockerfile.cfg"
expect "and the built image has no proxy in Env" "^0$" "docker inspect -f '{{json .Config.Env}}' cfg | grep -ci proxy"
printf '{"proxies":{"default":{"http-proxy":"http://user:pass@%s:8080"}}}' $PIP > ~/.docker/config.json
expect "line 33: kebab-case keys in config.json are ignored" "^0$" "docker run --rm busybox env 2>&1 | grep -ci proxy"
rm ~/.docker/config.json

# ---- line 132: a proxy (here a web server) on the Linux host, reached from a bridge container
docker run -d --name lo --network host busybox sh -c 'echo HOST-OK >/tmp/index.html; httpd -f -p 127.0.0.1:7777 -h /tmp' >/dev/null; sleep 2
expect "control: it answers on the host loopback" "HOST-OK" "wget -qO- -T 5 http://127.0.0.1:7777/"
H="docker run --rm --add-host=host.docker.internal:host-gateway busybox wget -qO- -T 5"
expect "line 132: 127.0.0.1 inside a container is the container" "refused" "docker run --rm busybox wget -qO- -T 5 http://127.0.0.1:7777/"
expect "line 132: host-gateway does NOT reach a listener bound to 127.0.0.1" "refused" "$H http://host.docker.internal:7777/"
docker rm -f lo >/dev/null
docker run -d --name lo --network host busybox sh -c 'echo HOST-OK >/tmp/index.html; httpd -f -p 0.0.0.0:7777 -h /tmp' >/dev/null; sleep 2
expect "line 132: host-gateway reaches a listener bound to all addresses" "HOST-OK" "$H http://host.docker.internal:7777/"
done_case
