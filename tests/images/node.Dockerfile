ARG BASE=node:26.15.1-trixie-slim
FROM ${BASE}
# LATEST=1 turns every @version below into @latest
ARG LATEST=0
RUN printf '#!/bin/sh\nif [ "$LATEST" = 1 ]; then echo "$@" | sed "s/@[0-9][0-9.]*/@latest/g"; else echo "$@"; fi\n' > /usr/local/bin/pin && chmod +x /usr/local/bin/pin
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
RUN npm install -g $(pin yarn@1.22.22 pnpm@12.30.1)
RUN mkdir -p /opt/berry && cd /opt/berry && npm install -q $(pin @yarnpkg/cli-dist@4.19.0)
RUN mkdir -p /app && cd /app && npm init -y >/dev/null && npm install -q $(pin undici@8.14.1 axios@1.23.0 https-proxy-agent socks-proxy-agent)
