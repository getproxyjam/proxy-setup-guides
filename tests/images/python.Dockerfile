FROM python:3.14.11-slim
RUN pip install -q "httpx[socks]==0.29.0" aiohttp==3.14.5 aiohttp-socks==0.12.0 requests==2.34.2 pysocks==1.7.1 ruff
RUN python -m venv /opt/nosocks && /opt/nosocks/bin/pip install -q httpx==0.29.0 requests==2.34.2
