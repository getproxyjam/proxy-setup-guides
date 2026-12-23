FROM node:26.15.1-trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
RUN npm install -g yarn@1.22.22 pnpm@12.30.1
RUN mkdir -p /opt/berry && cd /opt/berry && npm install -q @yarnpkg/cli-dist@4.19.0
RUN mkdir -p /app && cd /app && npm init -y >/dev/null && npm install -q undici@8.14.1 axios@1.23.0 https-proxy-agent socks-proxy-agent
