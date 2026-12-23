---
title: "pip Proxy Setup: --proxy, pip.conf, Env Vars and SOCKS"
description: "Run pip through an HTTP proxy with --proxy, PIP_PROXY, pip.conf or standard env vars, keep passwords out of config, and know where SOCKS breaks."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/pip-proxy-configuration"
primary_keyword: "pip proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://pip.pypa.io/en/stable/user_guide/"
  - "https://pip.pypa.io/en/stable/cli/pip/"
  - "https://pip.pypa.io/en/stable/topics/configuration/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=pip-proxy-configuration"
related:
  - "python-proxy-configuration-socks-http"
  - "curl-proxy-configuration"
  - "git-http-ssh-proxy-configuration"
  - "embedding-proxy-in-application-code"
---

Pass the proxy with `--proxy`, in the form `scheme://[user:passwd@]proxy.server:port`. This installs one package through a proxy and touches no file:

```bash
python -m pip install requests --proxy "$PIP_PROXY_URL"
```

Set `PIP_PROXY_URL` to something like `http://proxy.example.com:8080` first. Use the `python -m pip` form so you know which interpreter's pip you are configuring. If you buy a static residential proxy such as a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=pip-proxy-configuration) ISP plan (HTTP and SOCKS5), use its HTTP port for pip, for reasons covered below.

Tested on 2026-12-23: pip 26.3.1 on Python 3.14.11 (python:3.14.11-slim), against a local authenticated test proxy.

## Four ways to set it

1. **Flag:** `--proxy URL` on any pip command. Highest priority.
2. **Pip's own variable:** `PIP_PROXY`. Pip turns any option into `PIP_<UPPER_LONG_NAME>` with dashes replaced by underscores, so this equals `--proxy`.
3. **Standard variables:** `http_proxy`, `https_proxy` and `no_proxy`. These are what other tools already read, so one export can serve pip, curl and friends. Add `--no-proxy-env` to make pip ignore them (an explicit `--proxy` is still used).
4. **Config file:** a `proxy` key.

```ini
[global]
proxy = http://proxy.example.com:8080
```

Precedence is: command line, then environment variables, then config files; inside a file, a command section such as `[install]` beats `[global]`.

## Where pip.conf lives

Pip has three levels: `global`, `user` and `site` (per virtualenv or Python installation). Files are read in that order, later ones overriding earlier ones, and `PIP_CONFIG_FILE` is loaded last (set it to the null device to disable all files). Typical user locations are `$HOME/.config/pip/pip.conf` on Linux, `$HOME/Library/Application Support/pip/pip.conf` on macOS when that folder exists, and `%APPDATA%\pip\pip.ini` on Windows. A virtualenv uses `$VIRTUAL_ENV/pip.conf`. Do not memorize this; ask pip:

```bash
python -m pip config debug
python -m pip config list
```

`config debug` prints every candidate path and whether it exists, and `config list` shows the values pip actually resolved, including the environment layer. In a test, a proxy set through `PIP_PROXY` appeared in that output with its credentials in plain text, so do not paste the output into tickets without checking it.

## Credentials without leaking them

`user:passwd@` in the URL works, but the URL then sits in shell history, `ps`, and any config file you save it to. Better options:

- Build the URL from secrets at run time and keep it in an environment variable: `export PIP_PROXY="http://$PROXY_USER:$PROXY_PASS@proxy.example.com:8080"`. In CI, store the pieces as secrets.
- Keep a per-user file with `chmod 600` instead of a project file that may be committed.
- Percent-encode special characters in the username and password: `@` becomes `%40`, `:` becomes `%3A`, `/` becomes `%2F`. Python can do it for you: `python -c "import urllib.parse as u; print(u.quote('p@ss', safe=''))"`.

Avoid putting the proxy into a `requirements.txt` or any file under version control.

## TLS settings: be careful

If your network re-signs HTTPS, point pip at the CA bundle with `--cert /path/to/bundle.pem` (`PIP_CERT`). Per the CLI reference it is a PEM-encoded bundle and, once given, overrides the default, so include the public roots too if you still need them.

`--trusted-host HOST` marks a host as trusted "even though it does not have valid or any HTTPS". That removes the check for that host, so use it only for an internal mirror you control, never as a general workaround for proxy errors. It can be repeated or set in a config file on several lines.

## SOCKS: not a drop-in

The pip user guide describes `--proxy` as `scheme://...` but documents no SOCKS-specific setup. In testing on Python 3.14:

- `--proxy socks5h://...` without extra packages failed with `pip._vendor.requests.exceptions.InvalidSchema: Missing dependencies for SOCKS support.`
- After installing PySocks into the same environment, pip 26.3.1 then raised `TypeError: PoolKey.__new__() got an unexpected keyword argument 'key_proxy_ssl_context'` before connecting.

Other Python or pip combinations may behave differently, but treat SOCKS as unreliable for pip. Practical choices: use the provider's HTTP port, or run a local forwarder that accepts HTTP and speaks SOCKS5 upstream, or use [ProxyChains](../../proxy-routing-tunneling/proxychains-linux-chain-configuration/) around the command. For Python code rather than pip itself, see the [Python proxy guide](../../scraping-data-extraction/python-proxy-configuration-socks-http/).

## Verify

Run with `-vv` and watch what pip says about the connection:

```bash
python -m pip download six --no-deps -d /tmp/dl -vv --proxy "$PIP_PROXY_URL"
```

For a real check, make the proxy fail on purpose: point `--proxy` at a closed port and confirm the same command now fails, which shows pip was not quietly going direct. Provider-side logs, or a local test proxy that prints incoming `CONNECT pypi.org:443` lines, give direct evidence.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `ERROR: Could not find a version that satisfies the requirement six (from versions: none)` | Often a network problem: a wrong port, a rejected login and no route at all ended this way. | Re-run with `-vv` and read the `Could not fetch URL` line. |
| `Tunnel connection failed: 407 Proxy Authentication Required` | Bad or missing credentials. | Fix the login and percent-encode special characters. |
| `Failed to establish a new connection: [Errno 111] Connection refused` | Nothing is listening on the proxy port. | Check host and port. |
| `Your proxy appears to only use HTTP and not HTTPS, try changing your proxy URL to be HTTP.` | `https://` proxy URL on a plain HTTP port. | Use `http://`. |
| `pip._vendor.requests.exceptions.InvalidSchema: Missing dependencies for SOCKS support.` | A SOCKS URL without PySocks installed. | Use the HTTP port; see the SOCKS section. |
| `TypeError: PoolKey.__new__() got an unexpected keyword argument 'key_proxy_ssl_context'` | A SOCKS URL with PySocks installed, on the tested versions. | Use the HTTP port. |
| The proxy from your config is ignored | `--isolated` skips `PIP_*` variables and the user config file (it still read `https_proxy` in the test). A stray `PIP_CONFIG_FILE` can also override your file. | Check `pip config debug`. |
| A certificate verification failure | Something on the path re-signs TLS. | Use `--cert`, not `--trusted-host`. |

## Undo

```bash
unset PIP_PROXY http_proxy https_proxy no_proxy
python -m pip config unset global.proxy
```

For one command, add `--no-proxy-env` and omit `--proxy`. Plan pricing is on the [ProxyJam pricing page](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=pip-proxy-configuration).
