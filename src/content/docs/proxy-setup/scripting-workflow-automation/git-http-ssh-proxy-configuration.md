---
title: "Git Proxy Settings for HTTPS and SSH Remotes"
description: "Set, check and unset a Git proxy: http.proxy per host, environment variables and NO_PROXY, credential helpers, certificate errors and SSH ProxyCommand."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/git-http-ssh-proxy-configuration"
primary_keyword: "git proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://git-scm.com/docs/git-config"
  - "https://man.openbsd.org/ssh_config"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=git-http-ssh-proxy-configuration"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=git-http-ssh-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "docker-daemon-container-proxy-setup"
  - "embedding-proxy-in-application-code"
  - "linux-desktop-proxy-setup"
---

For HTTPS remotes, set `http.proxy` (preferably scoped to one host) to an HTTP or SOCKS5 proxy URL. SSH remotes ignore that setting and need a `ProxyCommand` in `~/.ssh/config`.

Tested on 2026-12-23: Git 2.47.3, OpenSSH 10.0p2 and Ncat 7.95 (debian:trixie-slim), against a local authenticated test proxy. HTTPS remotes ran against github.com and SSH remotes against a local test server; `nc -X connect` worked only on a proxy port without a login, `nc -X 5` was tried only against a proxy that requires one, and the Windows `connect.exe` block was not run. The `NO_PROXY`, `--get-urlmatch` and `http.sslCAInfo` behaviour was checked the same day with Git 2.47.3.

Git uses two completely separate network stacks depending on your remote URL:

- **HTTPS remotes** (`https://github.com/org/repo.git`) run through `libcurl` and obey `http.proxy`, `remote.<name>.proxy`, and `https_proxy` / `all_proxy` environment variables.
- **SSH remotes** (`git@github.com:org/repo.git` or `ssh://...`) spawn `ssh` directly, ignoring every `git config http.proxy` setting on your machine.

The unencrypted `git://` protocol is a third case: it ignores `http.proxy` and uses `core.gitProxy`. This page is about your Git client settings, not the separate GitProxy push-policy server from FINOS.

Check which transport your repository uses with `git remote -v` before configuring your [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=git-http-ssh-proxy-configuration) static residential (ISP) endpoint.

## HTTPS remotes: scope the proxy and protect passwords

Setting a blanket global `http.proxy` with `user:password@` inside `~/.gitconfig` causes two problems: it writes your proxy password in cleartext to disk, and it sends traffic intended for private intranet Git servers out to the external proxy.

Instead, scope `http.<url>.proxy` to the external Git host and include **only the username** in the URL. When Git sees `user@host:port` with no password, it prompts once and stores the secret in your active `credential.helper` (macOS Keychain, Windows Credential Manager, or `libsecret` on Linux):

```bash
# Route only github.com HTTPS operations through an HTTP proxy
git config --global http.https://github.com.proxy "http://proxyuser@proxy.example.com:8080"

# Or use SOCKS5 with remote DNS resolution (socks5h://) via libcurl
git config --global http.https://github.com.proxy "socks5h://proxyuser@proxy.example.com:1080"
```

Useful variations supported by `git-config`:

- **Global proxy with an intranet bypass.** If almost every host needs the proxy except `git.internal.example`, set a global `http.proxy` and override the internal prefix with an empty string:
  ```bash
  git config --global http.proxy "http://proxyuser@proxy.example.com:8080"
  git config --global http.https://git.internal.example.proxy ""
  ```
- **Single repository or single remote.** Inside one checkout, run `git config remote.origin.proxy "http://proxyuser@proxy.example.com:8080"` so no other repository is affected.
- **One-off command without touching config files.** Pass `-c` on a single `clone` or `fetch`:
  ```bash
  git -c http.proxy="http://proxyuser@proxy.example.com:8080" clone https://github.com/org/repo.git
  ```
- **Explicit proxy authentication scheme.** Git defaults `http.proxyAuthMethod` to `anyauth` (waiting for an HTTP `407` challenge). When a gateway requires a specific method (`basic`, `digest`, `negotiate`, or `ntlm`), lock it down with:
  ```bash
  git config --global http.proxyAuthMethod basic
  ```

Note from the Git documentation: whatever HTTP proxy you pick must be transparent at the payload layer and must not rewrite, compress-transform, or buffer chunked smart-HTTP streams, or large `git clone` and `git push` packfile transfers will abort mid-stream.

## Environment variables and NO_PROXY

Without `http.proxy`, Git follows the usual libcurl variables. They suit a single shell session or a CI job:

```bash
export HTTPS_PROXY="http://proxyuser@proxy.example.com:8080"
export NO_PROXY="git.internal.example"
```

In our test, `NO_PROXY` also won over a configured `http.proxy`: a listed host was contacted directly. If a remote ignores your proxy, check that variable. Git has no `http.noProxy` or `https.proxy` setting, although some examples online use them; for a per-host exception in config, use the empty `http.<url>.proxy` value shown above.

## Certificate errors behind an inspecting proxy

A company proxy that decrypts HTTPS signs sites with its own certificate authority, and Git then reports that the certificate signer or issuer is not trusted. Get the CA certificate from your network administrator and trust it for that host:

```bash
git config --global http.https://git.example.com.sslCAInfo /path/to/company-ca.pem
```

The file replaces the default CA bundle for matching URLs. Do not set `http.sslVerify` to `false`: it lets anyone on the path impersonate the server. When the proxy URL itself is `https://` with a private CA, the setting is `http.proxySSLCAInfo` instead.

## SSH remotes: configure OpenSSH ProxyCommand

To tunnel `git@github.com:...` over an HTTP `CONNECT` or [SOCKS5 proxy](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=git-http-ssh-proxy-configuration), edit `~/.ssh/config` (with `chmod 600 ~/.ssh/config`) and define a `ProxyCommand` for that Git host.

### macOS and Linux (OpenBSD `nc` / `ncat`)

On macOS and most Linux distributions, `nc` (OpenBSD netcat) supports `-X 5` for SOCKS5 and `-X connect` for HTTP `CONNECT`:

```sshconfig
# ~/.ssh/config (unauthenticated or IP-allowlisted proxy)
Host github.com
    HostName github.com
    User git
    # SOCKS5 proxy:
    ProxyCommand nc -X 5 -x proxy.example.com:1080 %h %p
    # Or HTTP CONNECT proxy:
    # ProxyCommand nc -X connect -x proxy.example.com:8080 %h %p
```

If your proxy requires username and password authentication on macOS or Linux, OpenBSD `nc` accepts `-P proxyuser` for HTTP `CONNECT` (prompting interactively), or you can use `ncat` (from the Nmap suite), which supports `--proxy-auth` for both HTTP and SOCKS5:

```sshconfig
Host github.com
    HostName github.com
    User git
    ProxyCommand ncat --proxy proxy.example.com:1080 --proxy-type socks5 --proxy-auth proxyuser:proxypass %h %p
```

Because `~/.ssh/config` has no native keychain helper for `ncat --proxy-auth`, IP-allowlisting your workstation in the ProxyJam dashboard avoids storing credentials inside `~/.ssh/config` altogether. If a corporate firewall blocks outbound port `22` even through the proxy, switch `HostName` to `ssh.github.com` and add `Port 443`.

### Windows (Git for Windows `connect.exe`)

Git for Windows bundles `connect.exe` inside `C:\Program Files\Git\mingw64\bin\connect.exe`. Use `-S` for SOCKS5 or `-H` for HTTP `CONNECT`:

```sshconfig
Host github.com
    HostName github.com
    User git
    ProxyCommand "C:/Program Files/Git/mingw64/bin/connect.exe" -S proxy.example.com:1080 %h %p
```

## Verify the active route

To see which proxy value applies to one remote, after host-scoped rules are matched:

```bash
git config --get-urlmatch http.proxy https://github.com/org/repo.git
```

No output means no config rule matches, but environment variables can still apply. To confirm that Git actually used the proxy, inspect the handshake:

```bash
# Inspect libcurl proxy handshake for HTTPS remotes (redact tokens before sharing output!)
GIT_CURL_VERBOSE=1 git ls-remote https://github.com/git/git.git HEAD

# Inspect OpenSSH ProxyCommand handshake for SSH remotes
GIT_SSH_COMMAND="ssh -v" git ls-remote git@github.com:org/repo.git HEAD
```

In `GIT_CURL_VERBOSE=1` output, look for `CONNECT github.com:443` (or the SOCKS5 negotiation), `HTTP/1.1 200 Connection established` and a `Connected to proxy.example.com` line naming the proxy port. Warning: `GIT_CURL_VERBOSE=1` prints `Proxy-Authorization` and `Authorization` headers to your terminal, so avoid running it in public CI build logs.

To list every active proxy rule across system, global, and repo configs (along with the exact file defining each line), run:

```bash
git config --list --show-origin | grep -i proxy
```

## Remove or reset stale proxy rules

Developers frequently get `Failed to connect to ... port 8080` weeks after leaving a test network because an old rule lingered in one of Git's three config scopes:

```bash
git config --global --unset-all http.proxy
git config --global --unset http.https://github.com.proxy
git config --local --unset-all http.proxy
```

`--unset` and `--unset-all` exit with code 5 when the key is not there, which is harmless here. Also check `env | grep -i proxy` in your shell; `http_proxy`, `https_proxy`, and `ALL_PROXY` still apply to Git whenever `http.proxy` is unset.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `CONNECT tunnel failed, response 407` | Wrong proxy password. Special characters in an inline password can also cause it. | Omit the password so the credential helper supplies it, or percent-encode it. |
| `could not read Password for 'http://proxyuser@proxy.example.com:8080': terminal prompts disabled` | Username-only URL with no stored password and no way to prompt. | Run once interactively with a credential helper. |
| `Failed to connect to proxy.example.com port 8081 after 0 ms: Could not connect to server` | Wrong port, or a stale proxy rule. | Fix or unset the setting. |
| `GnuTLS, handshake failed: An unexpected TLS packet was received.` | `https://` proxy URL on a plain HTTP port. | Use `http://`. |
| `server verification failed: certificate signer not trusted` | An inspecting proxy or private server uses a CA that Git does not know. | Set `http.<url>.sslCAInfo`. |
| `User was rejected by the SOCKS5 server (1 1).` | Wrong SOCKS5 login. | Check the credentials. |
| `nc: authentication method negotiation failed` | The SOCKS5 proxy wants a login, which OpenBSD `nc` cannot send. | Use `ncat --proxy-auth`. |
| `nc: Unable to read proxy passphrase` | `nc -P` had no terminal to prompt on. | Run from a terminal or use `ncat`. |
| `Ncat: Error: authentication failed.` (SOCKS5) or `Ncat: Proxy returned status code 407.` (HTTP) | Wrong `--proxy-auth` value. | Check the login. |
| A large clone stops partway through | Something on the path cuts long transfers. | Try the SOCKS5 port if there is one. |
| Submodules skip your repo-local proxy | Each submodule has its own config. | Use a global host-scoped rule or `-c http.proxy=...`. |
