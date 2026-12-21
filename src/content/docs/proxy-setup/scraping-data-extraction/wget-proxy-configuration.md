---
title: "Wget Proxy Setup: Env Vars, Auth, and wgetrc"
description: "Route GNU Wget downloads through an HTTP or HTTPS proxy using environment variables, CLI flags, or .wgetrc, pass Basic auth safely, and handle SOCKS5."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/wget-proxy-configuration"
primary_keyword: "wget proxy"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://www.gnu.org/software/wget/manual/html_node/Proxies.html"
  - "https://www.gnu.org/software/wget/manual/html_node/Wgetrc-Commands.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=wget-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "proxychains-linux-chain-configuration"
  - "linux-desktop-proxy-setup"
  - "python-proxy-configuration-socks-http"
---

Unlike `curl`, which exposes a dedicated `-x` flag, GNU Wget configures proxies through **lowercase environment variables**, **`.wgetrc` startup directives**, or inline **`-e` (`--execute`)** overrides. A self-contained command that routes a single HTTPS request without touching your shell environment or `~/.wgetrc` looks like this:

```bash
wget -qO- \
  -e use_proxy=yes \
  -e https_proxy=http://proxy.example.com:8080 \
  --proxy-user="username" \
  --proxy-password="password" \
  https://api.ipify.org
```

Notice the scheme in `https_proxy=http://proxy.example.com:8080`: `https_proxy` selects which proxy Wget uses for `https://` target URLs, while `http://` describes the plain TCP `CONNECT` transport to your proxy port (such as the HTTP port of a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=wget-proxy-configuration) static residential ISP proxy). Wget still negotiates end-to-end TLS with the target website inside the `CONNECT` tunnel and validates the website's certificate normally.

## Three ways to configure a proxy in Wget

### 1. Environment variables (best for scripts and CI jobs)

GNU Wget reads lowercase `http_proxy`, `https_proxy`, `ftp_proxy`, and `no_proxy` out of the box (some builds ignore uppercase `HTTP_PROXY` for security reasons in CGI contexts, so always export the lowercase variables for Wget):

```bash
export http_proxy="http://proxy.example.com:8080"
export https_proxy="http://proxy.example.com:8080"
export no_proxy="localhost,127.0.0.1,.internal.example"

wget --proxy-user="username" --proxy-password="$PROXY_PASS" https://example.com/archive.tar.gz
```

`no_proxy` accepts a comma-separated list of domain suffixes or hostnames that should connect directly. To bypass every configured proxy for one command without unsetting variables, add `--no-proxy`:

```bash
wget --no-proxy http://127.0.0.1:9090/metrics
```

### 2. Inline `-e` flags (best for one-off commands)

Any command valid inside `.wgetrc` can be passed on the command line after `-e`. Set both `http_proxy` and `https_proxy` if an `http://` download might redirect (`301`/`302`) to an `https://` mirror:

```bash
wget \
  -e use_proxy=on \
  -e http_proxy="http://proxy.example.com:8080" \
  -e https_proxy="http://proxy.example.com:8080" \
  --proxy-user="username" \
  --proxy-password="$PROXY_PASS" \
  http://example.com/latest.tar.gz
```

If you only set `-e http_proxy=...` and the server redirects to `https://cdn.example.com/latest.tar.gz`, Wget fetches the first hop over the proxy and fetches the redirected `https://` file directly over your local IP!

### 3. `~/.wgetrc` file (keeps passwords out of `ps`)

Command-line arguments such as `--proxy-password=...` are visible in the OS process table (`ps aux`) while a large download runs. On shared Linux hosts, store the proxy configuration in `~/.wgetrc` (or a dedicated file referenced via `WGETRC=/path/to/job.wgetrc`) locked to mode `600`:

```bash
install -m 600 /dev/null ~/.wgetrc
cat <<'EOF' > ~/.wgetrc
use_proxy = on
http_proxy = http://proxy.example.com:8080
https_proxy = http://proxy.example.com:8080
no_proxy = localhost,127.0.0.1,.internal.example
proxy_user = your_username
proxy_password = your_password
EOF
```

Startup file directives override environment variables, and `--no-proxy` on the command line still overrides `.wgetrc` whenever you need a direct fetch.

## Authentication and SOCKS5 limitations in GNU Wget

Two hard protocol boundaries documented in the GNU Wget manual trip users up when porting commands from `curl`:

1. **HTTP Basic proxy auth only.** For proxy authorization, GNU Wget 1.x implements only the `Basic` scheme. If a corporate gateway demands `NTLM` or `Negotiate` (Kerberos), Wget cannot complete the handshake on its own; use `curl --proxy-ntlm` / `--proxy-negotiate` or a local authenticating forwarder.
2. **No native `socks5://` scheme in GNU Wget 1.x.** Passing `https_proxy=socks5://host:1080` to standard `wget` fails with an unsupported scheme or proxy parsing error (several online tutorials show `socks5://` inside `.wgetrc`, which does not work in GNU Wget 1.x). You have three clean options when you have a SOCKS5 proxy:
   - Use your provider's HTTP `CONNECT` port instead (ProxyJam static residential proxies support HTTP and SOCKS5).
   - Switch the download command to [cURL with `socks5h://`](../curl-proxy-configuration/): `curl -fLO -x socks5h://user:pass@host:1080 https://example.com/file.zip`.
   - On Linux, wrap `wget` with [ProxyChains-NG](../../proxy-routing-tunneling/proxychains-linux-chain-configuration/) (`proxychains4 -q wget https://example.com/file.zip`) with `proxy_dns` enabled in `proxychains.conf`.

## Verify the exit IP and inspect headers

Run Wget with `-S` (`--server-response`) or `--debug` against an IP-echo endpoint to verify both the tunnel and the outbound address:

```bash
wget -qSO- \
  -e use_proxy=on \
  -e https_proxy="http://proxy.example.com:8080" \
  --proxy-user="username" \
  --proxy-password="$PROXY_PASS" \
  https://api.ipify.org
```

Confirm the printed body matches the IP listed in your ProxyJam dashboard, and confirm stderr prints `HTTP/1.1 200 OK` from the target server.

## Common errors and fixes

- **`Proxy tunneling failed: Proxy Authentication RequiredUnable to establish SSL connection.`** Wget reached the proxy and sent `CONNECT`, and the proxy returned HTTP `407`. Check `--proxy-user` and `--proxy-password` (or percent-encode `@`, `:`, and `#` if you embedded `user:pass@` inside the proxy URL).
- **`Error parsing proxy URL https://...` or immediate TLS failure to the proxy.** You wrote `https://proxy.example.com:8080` on a plain HTTP proxy port. Change the value of `https_proxy` to `http://proxy.example.com:8080`.
- **Direct IP shown even though `HTTPS_PROXY` is set.** You exported uppercase `HTTPS_PROXY` without lowercase `https_proxy`. Export lowercase `https_proxy` and `http_proxy`.
- **Rate limits during recursive mirroring (`wget -m` / `-r`).** A single static proxy keeps one IP across requests; add `--wait=2 --random-wait` and obey `robots.txt` and target site terms rather than hammering an origin server from a single address.
