FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl wget git openssh-client netcat-openbsd ncat && rm -rf /var/lib/apt/lists/*
