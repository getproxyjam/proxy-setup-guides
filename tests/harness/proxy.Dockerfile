FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends squid apache2-utils dante-server && rm -rf /var/lib/apt/lists/*
# Fake, throwaway credentials. "user:pass" and friends match the placeholders in the guides.
RUN set -e; touch /etc/squid/passwd; \
    for c in testuser:testpass user:pass proxyuser:proxypass myuser:mypassword 'special:p@ss:w0rd'; do \
      u="${c%%:*}"; p="${c#*:}"; htpasswd -b /etc/squid/passwd "$u" "$p"; \
      useradd -M -s /usr/sbin/nologin "$u"; echo "$u:$p" | chpasswd; \
    done; chmod 644 /etc/squid/passwd
COPY squid.conf /etc/squid/squid.conf
COPY danted.conf /etc/danted.conf
CMD ["sh", "-c", "danted -D -f /etc/danted.conf && exec squid -N -f /etc/squid/squid.conf"]
