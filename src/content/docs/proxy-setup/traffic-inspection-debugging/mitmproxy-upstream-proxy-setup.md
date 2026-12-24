---
title: "mitmproxy: Install, Upstream Proxy Mode and Auth"
description: "What mitmproxy does, how to install it, chain mitmproxy, mitmweb or mitmdump to an upstream proxy with auth, trust the CA, and save or replay flows."
section: "traffic-inspection-debugging"
slug: "proxy-setup/traffic-inspection-debugging/mitmproxy-upstream-proxy-setup"
primary_keyword: "mitmproxy"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://docs.mitmproxy.org/stable/concepts/certificates/"
  - "https://docs.mitmproxy.org/stable/overview/installation/"
  - "https://github.com/mitmproxy/mitmproxy/blob/main/mitmproxy/tools/web/webaddons.py"
  - "https://github.com/mitmproxy/mitmproxy/blob/main/mitmproxy/proxy/layers/http/_upstream_proxy.py"
  - "https://github.com/mitmproxy/mitmproxy/blob/main/mitmproxy/proxy/layers/tls.py"
  - "https://github.com/mitmproxy/mitmproxy/blob/main/mitmproxy/proxy/mode_specs.py"
  - "https://docs.mitmproxy.org/stable/concepts/modes/"
  - "https://docs.mitmproxy.org/stable/concepts/options/"
  - "https://docs.mitmproxy.org/stable/"
  - "https://github.com/mitmproxy/mitmproxy/blob/main/LICENSE"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "charles-proxy-upstream-setup"
  - "fiddler-classic-upstream-proxy"
  - "curl-proxy-configuration"
  - "forward-proxy-vs-reverse-proxy"
---

`mitmproxy` normally connects straight from your machine to the destination server after inspecting a request. When you need to inspect decrypted HTTP/HTTPS requests locally *and* have those requests exit from a remote IP address, such as a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/), start it in **upstream proxy mode**: `mitmproxy --mode upstream:http://host:port --set upstream_auth="username:password"`.

## What is mitmproxy?

mitmproxy is a free, open source (MIT license) intercepting proxy for HTTP and HTTPS. You point a client at it, then read, pause, change or replay its requests and responses. Developers use it to debug APIs and mobile apps and to test software they are allowed to inspect.

| Command | Interface | Typical use |
|---|---|---|
| `mitmproxy` | Terminal UI | Interactive debugging over SSH or in a shell |
| `mitmweb` | Browser UI | Clicking through flows visually |
| `mitmdump` | No UI | Logging, saving and Python addons in scripts |

The default **regular** mode goes directly to the destination. This guide covers **upstream** mode, which hands every request to a second proxy. Other modes, such as reverse, transparent, WireGuard and local capture, change how traffic reaches mitmproxy and are described in the official modes documentation.

## Install mitmproxy

- **macOS:** `brew install --cask mitmproxy`, or a standalone binary from mitmproxy.org (Apple Silicon only).
- **Linux:** the standalone binaries from mitmproxy.org. Distribution packages often lag behind the current release.
- **Windows:** the installer from mitmproxy.org or the Microsoft Store.
- **Python users:** `uv tool install mitmproxy`.

Run `mitmproxy --version` to confirm the install.

## Start in upstream mode

All three tools in the suite (`mitmproxy` terminal UI, `mitmweb` browser UI on port `8081`, and `mitmdump` scriptable CLI) accept the exact same `--mode upstream:...` and authentication options:

```bash
mitmproxy \
  --mode upstream:http://proxy.example.com:8080 \
  --set upstream_auth="username:password"
```

By default, mitmproxy listens on port `8080` on all interfaces, so add `--listen-host 127.0.0.1` when only this computer should reach it. It forwards every incoming HTTP request and HTTPS `CONNECT` tunnel unconditionally to `proxy.example.com:8080`.

## Protocol rules that save debugging time

1. **Upstream mode accepts `http://` and `https://` specs only.** In mitmproxy's `mode` parser (`upstream:SPEC`), `SPEC` takes an `http` or `https` scheme, and `http` is assumed when you leave it out. Use `http://` for standard HTTP `CONNECT` proxy ports (even when inspecting `https://` websites), and `https://` only when the upstream proxy port itself expects TLS on connection setup.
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

# mitmweb opens http://127.0.0.1:8081 and protects it with a random
# token included in the URL it opens or prints. To keep one password
# across restarts, set the web_password option.

# Terminal 2: test plain HTTP or HTTPS with mitmproxy's generated CA
curl -x http://127.0.0.1:8080 \
  --cacert ~/.mitmproxy/mitmproxy-ca-cert.pem \
  https://api.ipify.org
```

If you are capturing traffic from a physical iPhone or Android test device on the same LAN, bind `--listen-host 0.0.0.0` (or your workstation's private LAN IP), permit TCP `8080` in your host firewall for that private subnet only, and enter `<workstation-lan-ip>:8080` in the phone's Wi-Fi proxy menu. Never expose a local mitmproxy listener on a public interface.

## Step 2: Trust the mitmproxy CA certificate safely

Without trusting mitmproxy's local root CA, plain `http://` flows appear in full while `https://` requests fail TLS verification on the client.

![The mitm.it page opened through mitmproxy, offering certificate downloads for Windows, Linux, macOS, iOS and Android](../../../../assets/screenshots/mitmproxy-mitm-it-certificates.png)

1. Confirm traffic already passes through the chain by opening `http://mitm.it` in the proxied browser or app environment. If you see the message *"If you can see this, traffic is not going through mitmproxy."*, fix your client proxy setting before touching certificates.
2. Download the platform certificate from that page (`.p12` for Windows, `.pem` for Linux, macOS and iOS, `.cer` for Android) for your test OS or browser profile and mark it trusted for websites:
   - **Isolated Firefox profile:** import `~/.mitmproxy/mitmproxy-ca-cert.pem` under **Settings > Privacy and security > Certificates > View Certificates > Authorities**. This keeps the debug CA out of your main OS trust store.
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

![mitmweb flow list with HTTP and HTTPS test requests to example domains and the status bar showing upstream mode to 203.0.113.10 port 8080](../../../../assets/screenshots/mitmweb-upstream-flow-list.png)

What the upstream proxy sees: for `https://` targets, mitmproxy terminates the client's local TLS session and opens a fresh TLS session through the upstream proxy's `CONNECT` tunnel to the origin server (verifying the origin's real certificate unless you disable verification, which you should avoid). The upstream proxy provider sees the destination `host:port` and TLS ciphertext, never your decrypted payloads or local `mitm.it` CA key.

## Save, replay and modify flows

`mitmdump` can record a session through the upstream proxy and read it back later:

```bash
# Set upstream_auth in config.yaml, or add --set upstream_auth to the two commands that connect
# Record
mitmdump --mode upstream:http://proxy.example.com:8080 -w session.mitm

# Print the saved flows without starting a proxy
mitmdump -nr session.mitm

# Send the saved requests again through the upstream proxy
mitmdump --mode upstream:http://proxy.example.com:8080 -C session.mitm
```

To add a test header to every request, pass `--modify-headers '/~q/X-Debug/1'`. These commands were checked with mitmproxy 12.3.2 (the `mitmproxy/mitmproxy` Docker image) on 2026-12-23 over plain HTTP, against a local authenticated test proxy.

Replaying repeats the original action, so avoid it for orders, deletes and other requests that change data. Saved flow files hold cookies, tokens and request bodies, and in our plain HTTP test the flow also carried the `Proxy-Authorization` header with the upstream login. Treat them as secrets.

Tested on 2026-12-24: mitmproxy 12.3.2 and curl 8.14.1 on Linux, against a local authenticated test proxy. The test covered upstream mode, the CA setup, the config file and the saved flows, not phones, Windows or macOS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `Upstream proxy <address> refused HTTP CONNECT request: 407 ...` | `upstream_auth` is missing, mistyped or rejected. Plain HTTP requests show the upstream's own 407 page instead | Set `upstream_auth` as `username:password` and retest the same endpoint with curl |
| `The client does not trust the proxy's certificate for <host>` in the event log | The mitmproxy CA is not trusted on the client, or the app pins its certificate | Install the CA from `mitm.it`; for pinned apps use `--ignore-hosts` |
| `If you can see this, traffic is not going through mitmproxy.` at `http://mitm.it` | The client is not using the local listener | Set the client proxy to `127.0.0.1:8080`, or the workstation LAN IP from a phone |
| No flows appear | The client bypasses the listener | Check `no_proxy`, browser proxy extensions and Wi-Fi client isolation. Some apps, common on Android, ignore the system proxy setting and need a different capture mode |
| Startup fails with a SOCKS5 upstream address | Upstream mode accepts only `http` and `https` | Use the endpoint's HTTP port |
| The mitmweb page asks for a token or password | The web interface is protected by default | Open the URL with the token that mitmweb printed, or set `web_password` |

Press `E` in the console UI to open the event log.

## Cleanup

The CA private key lives in `~/.mitmproxy`. Anyone who copies it can impersonate HTTPS sites to devices that trust that certificate, so never share that folder.

Stop `mitmproxy`, revert any OS or browser proxy settings, delete `upstream_auth` from `~/.mitmproxy/config.yaml` if you no longer need it, and remove the mitmproxy root CA from any shared or mobile device you tested on.
