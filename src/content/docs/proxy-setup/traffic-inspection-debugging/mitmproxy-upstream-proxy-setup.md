---
title: "mitmproxy Upstream Proxy Mode and Auth"
description: "Chain mitmproxy, mitmdump, or mitmweb to an upstream HTTP or HTTPS proxy with authentication, trust the mitm.it CA safely, and verify the exit IP."
section: "traffic-inspection-debugging"
slug: "proxy-setup/traffic-inspection-debugging/mitmproxy-upstream-proxy-setup"
primary_keyword: "mitmproxy"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://docs.mitmproxy.org/stable/concepts/modes/"
  - "https://docs.mitmproxy.org/stable/concepts/options/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=mitmproxy-upstream-proxy-setup"
related:
  - "charles-proxy-upstream-setup"
  - "fiddler-classic-upstream-proxy"
  - "curl-proxy-configuration"
---

`mitmproxy` normally connects straight from your machine to the destination server after inspecting a request. When you need to inspect decrypted HTTP/HTTPS requests locally *and* have those requests exit from a remote IP address, such as a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=mitmproxy-upstream-proxy-setup), start it in **upstream proxy mode**.

All three tools in the suite (`mitmproxy` terminal UI, `mitmweb` browser UI on port `8081`, and `mitmdump` scriptable CLI) accept the exact same `--mode upstream:...` and authentication options:

```bash
mitmproxy \
  --mode upstream:http://proxy.example.com:8080 \
  --set upstream_auth="username:password"
```

By default, mitmproxy listens locally on `127.0.0.1:8080` (or `0.0.0.0:8080` unless restricted by `listen_host`) and forwards every incoming HTTP request and HTTPS `CONNECT` tunnel unconditionally to `proxy.example.com:8080`.

## Protocol rules that save debugging time

1. **Upstream mode accepts `http://` and `https://` specs only.** In mitmproxy's `mode` parser (`upstream:SPEC`), `SPEC` must begin with `http://` or `https://`. Use `http://` for standard HTTP `CONNECT` proxy ports (even when inspecting `https://` websites), and `https://` only when the upstream proxy port itself expects TLS on connection setup.
2. **What if you only have a SOCKS5 endpoint?** `--mode socks5` makes mitmproxy *listen* locally as a SOCKS5 server for clients; it does not connect *out* to an upstream SOCKS5 proxy. When using ProxyJam, pick the HTTP proxy port from your dashboard for mitmproxy's `upstream:` flag instead of the SOCKS5 port.
3. **Keep passwords out of `ps` on shared hosts.** Passing `--set upstream_auth="user:pass"` on the command line exposes credentials to other local users inspecting running processes. On multi-user Linux or macOS machines, put the configuration inside `~/.mitmproxy/config.yaml` with `chmod 600`:

```yaml
# ~/.mitmproxy/config.yaml
listen_host: "127.0.0.1"
listen_port: 8080
mode:
  - "upstream:http://proxy.example.com:8080"
upstream_auth: "username:password"
```

Start `mitmproxy` or `mitmweb` with zero flags, and it loads that file automatically. Remember to remove or comment out those lines when your session ends so future captures do not silently route through the remote proxy.

## Step 1: Point your client at the local listener

Keep the local listener bound to `127.0.0.1` when testing browsers or scripts on the same workstation:

```bash
# Terminal 1: start the web inspector chained to your upstream proxy
mitmweb --listen-host 127.0.0.1 --listen-port 8080 \
  --mode upstream:http://proxy.example.com:8080 \
  --set upstream_auth="user:pass"

# Terminal 2: test plain HTTP or HTTPS with mitmproxy's generated CA
curl -x http://127.0.0.1:8080 \
  --cacert ~/.mitmproxy/mitmproxy-ca-cert.pem \
  https://api.ipify.org
```

If you are capturing traffic from a physical iPhone or Android test device on the same LAN, bind `--listen-host 0.0.0.0` (or your workstation's private LAN IP), permit TCP `8080` in your host firewall for that private subnet only, and enter `<workstation-lan-ip>:8080` in the phone's Wi-Fi proxy menu. Never expose a local mitmproxy listener on a public interface.

## Step 2: Trust the mitmproxy CA certificate safely

Without trusting mitmproxy's local root CA, plain `http://` flows appear in full while `https://` requests fail TLS verification on the client.

1. Confirm traffic already passes through the chain by opening `http://mitm.it` in the proxied browser or app environment. If you see the message *"If you can see this, traffic is not passing through mitmproxy"*, fix your client proxy setting before touching certificates.
2. Download the platform certificate (`mitmproxy-ca-cert.pem` or `.cer`) for your test OS or browser profile and mark it trusted for websites:
   - **Isolated Firefox profile:** import `~/.mitmproxy/mitmproxy-ca-cert.pem` under **Settings > Privacy & Security > Certificates > View Certificates > Authorities**. This keeps the debug CA out of your main OS trust store.
   - **CLI tools (`curl`, Python `requests`, Node.js):** pass `--cacert`, `REQUESTS_CA_BUNDLE`, or `NODE_EXTRA_CA_CERTS=~/.mitmproxy/mitmproxy-ca-cert.pem` per command instead of installing a system-wide root CA.
3. For mobile apps or SDKs that enforce **certificate pinning**, exclude those domains from TLS interception so mitmproxy forwards their encrypted bytes untouched through the upstream proxy:

```bash
mitmproxy \
  --mode upstream:http://proxy.example.com:8080 \
  --set upstream_auth="user:pass" \
  --ignore-hosts '^pinned-api\.example\.com:443$'
```

## Step 3: Verify both halves of the chain

A working upstream setup satisfies two checks at once:

1. Run `curl -x http://127.0.0.1:8080 --cacert ~/.mitmproxy/mitmproxy-ca-cert.pem https://api.ipify.org`.
2. Confirm **mitmproxy's flow list** records `GET https://api.ipify.org/` with status `200` and decrypted headers, *and* confirm the response body prints your ProxyJam endpoint's public IP rather than your workstation's IP.

What the upstream proxy sees: for `https://` targets, mitmproxy terminates the client's local TLS session and opens a fresh TLS session through the upstream proxy's `CONNECT` tunnel to the origin server (verifying the origin's real certificate unless you disable verification, which you should avoid). The upstream proxy provider sees the destination `host:port` and TLS ciphertext, never your decrypted payloads or local `mitm.it` CA key.

## Troubleshooting and cleanup

- **`502 Bad Gateway` (`HttpException` / `ProxyError`) inside mitmproxy.** Open the mitmproxy event log (`E` key in the TUI). `407 Proxy Authentication Required` from upstream means `upstream_auth` is missing, malformed (`user:pass`), or rejected; `Connection refused` or timeout means the upstream host/port is unreachable or expects IP allowlisting.
- **No flows appear in mitmproxy at all.** The client is bypassing `127.0.0.1:8080`. Check `no_proxy` environment variables, browser extensions overriding system settings, or Wi-Fi client isolation when testing from a phone.
- **Clean up after debugging.** Stop `mitmproxy`, revert any OS or browser proxy settings, delete `upstream_auth` from `~/.mitmproxy/config.yaml` if you no longer need it, and remove the mitmproxy root CA from any shared or mobile device you tested on.
