FROM node:26.15.1-trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates chromium chromium-driver firefox-esr python3 python3-venv libnss3-tools curl && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL "https://github.com/mozilla/geckodriver/releases/download/v0.36.0/geckodriver-v0.36.0-linux-$(uname -m | sed 's/x86_64/64/').tar.gz" | tar -xz -C /usr/local/bin
RUN python3 -m venv /opt/py && /opt/py/bin/pip install -q selenium==4.55.0 playwright==1.66.1
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/pw
RUN mkdir -p /app && cd /app && npm init -y >/dev/null && PUPPETEER_SKIP_DOWNLOAD=1 npm install -q playwright@1.66.1 puppeteer@26.3.0 && npx playwright install --with-deps chromium >/dev/null
RUN /opt/py/bin/playwright install chromium >/dev/null
RUN mkdir -p /mcp && cd /mcp && npm init -y >/dev/null && npm install -q @playwright/mcp@0.0.88 && npx playwright install --with-deps chromium >/dev/null
