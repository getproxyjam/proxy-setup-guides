ARG BASE=node:26.15.1-trixie-slim
FROM ${BASE}
# LATEST=1 drops every library pin below
ARG LATEST=0
RUN printf '#!/bin/sh\nif [ "$LATEST" = 1 ]; then echo "$@" | sed "s/@[0-9][0-9.]*/@latest/g; s/==[0-9.]*//g"; else echo "$@"; fi\n' > /usr/local/bin/pin && chmod +x /usr/local/bin/pin
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates chromium chromium-driver firefox-esr python3 python3-venv libnss3-tools curl && rm -rf /var/lib/apt/lists/*
RUN v=v0.36.0; [ "$LATEST" != 1 ] || v=$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/mozilla/geckodriver/releases/latest | sed 's#.*/##'); \
    curl -fsSL "https://github.com/mozilla/geckodriver/releases/download/$v/geckodriver-$v-linux$(uname -m | sed 's/x86_64/64/; s/aarch64/-aarch64/').tar.gz" | tar -xz -C /usr/local/bin
RUN python3 -m venv /opt/py && /opt/py/bin/pip install -q $(pin selenium==4.55.0 playwright==1.66.1)
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/pw
RUN mkdir -p /app && cd /app && npm init -y >/dev/null && PUPPETEER_SKIP_DOWNLOAD=1 npm install -q $(pin playwright@1.66.1 puppeteer@26.3.0) && npx playwright install --with-deps chromium >/dev/null
RUN /opt/py/bin/playwright install chromium >/dev/null
RUN mkdir -p /mcp && cd /mcp && npm init -y >/dev/null && npm install -q $(pin @playwright/mcp@0.0.88) && npx playwright install --with-deps chromium >/dev/null
