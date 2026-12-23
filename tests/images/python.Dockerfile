ARG BASE=python:3.14.11-slim
FROM ${BASE}
# LATEST=1 drops the ==version pins
ARG LATEST=0
RUN S="httpx[socks]==0.29.0 aiohttp==3.14.5 aiohttp-socks==0.12.0 requests==2.34.2 pysocks==1.7.1 ruff"; \
    [ "$LATEST" != 1 ] || S=$(echo "$S" | sed 's/==[0-9.]*//g'); pip install -q $S
RUN S="httpx==0.29.0 requests==2.34.2"; [ "$LATEST" != 1 ] || S=$(echo "$S" | sed 's/==[0-9.]*//g'); \
    python -m venv /opt/nosocks && /opt/nosocks/bin/pip install -q $S
