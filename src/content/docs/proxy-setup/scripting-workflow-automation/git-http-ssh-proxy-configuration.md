---
title: "Git Proxy Setup for HTTPS and SSH Remotes"
description: "Configure Git http.proxy per host, store proxy passwords in a credential helper instead of plain text, and route SSH git remotes via ProxyCommand."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/git-http-ssh-proxy-configuration"
primary_keyword: "git proxy"
search_intent: "informational"
last_reviewed: "2026-12-18"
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

Git uses two completely separate network stacks depending on your remote URL:

- **HTTPS remotes** (`https://github.com/org/repo.git`) run through `libcurl` and obey `http.proxy`, `remote.<name>.proxy`, and `https_proxy` / `all_proxy` environment variables.
- **SSH remotes** (`git@github.com:org/repo.git` or `ssh://...`) spawn `ssh` directly, ignoring every `git config http.proxy` setting on your machine.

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

Never guess whether Git actually used the proxy; inspect the handshake directly:

```bash
# Inspect libcurl proxy handshake for HTTPS remotes (redact tokens before sharing output!)
GIT_CURL_VERBOSE=1 git ls-remote https://github.com/git/git.git HEAD

# Inspect OpenSSH ProxyCommand handshake for SSH remotes
GIT_SSH_COMMAND="ssh -v" git ls-remote git@github.com:org/repo.git HEAD
```

In `GIT_CURL_VERBOSE=1` output, look for `Connected to proxy.example.com` followed by `CONNECT github.com:443` (or the SOCKS5 negotiation) and `HTTP/1.1 200 Connection established`. Warning: `GIT_CURL_VERBOSE=1` prints `Proxy-Authorization` and `Authorization` headers to your terminal, so avoid running it in public CI build logs.

To list every active proxy rule across system, global, and repo configs (along with the exact file defining each line), run:

```bash
git config --list --show-origin | grep -i proxy
```

## Remove or reset stale proxy rules

Developers frequently get `Failed to connect to ... port 8080: Connection refused` weeks after leaving a test network because an old rule lingered in one of Git's three config scopes:

```bash
git config --global --unset-all http.proxy
git config --global --unset-all https.proxy
git config --global --unset http.https://github.com.proxy
git config --local --unset-all http.proxy
```

Also check `env | grep -i proxy` in your shell; `http_proxy`, `https_proxy`, and `ALL_PROXY` still apply to Git whenever `http.proxy` is unset.

## Troubleshooting

- ** HTTP `407 Proxy Authentication Required` in Git.** Special characters (`@`, `:`, `#`, `%`) inside an inline password break URL parsing. Either omit the password (`http://user@host:port`) so the credential helper passes it cleanly, or percent-encode special characters (`%40`, `%3A`).
- **`RPC failed; curl 56 Recv failure` during a large clone.** An intermediate proxy timed out or modified chunked transfer encoding. Test switching the URL scheme from `http://` to `socks5h://` if your provider exposes a SOCKS5 port, so TLS runs over a raw TCP socket without HTTP proxy parsing.
- **Git submodules ignore your repo-local proxy.** Submodule clones initialize their own `.git/modules/<name>/config`. Use `--global` host-scoped rules (`http.https://github.com.proxy`) or `-c http.proxy=...` on `git submodule update --init --recursive` so child invocations inherit the setting.
