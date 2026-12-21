---
title: "npm Proxy Setup: .npmrc, Env Vars, Yarn and pnpm"
description: "Route npm, Yarn and pnpm installs through an HTTP proxy with https-proxy, noproxy, env vars and a custom CA file, without leaking credentials."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/npm-yarn-proxy-configuration"
primary_keyword: "npm proxy"
search_intent: "informational"
last_reviewed: "2026-12-21"
sources:
  - "https://docs.npmjs.com/cli/v11/using-npm/config"
  - "https://docs.npmjs.com/cli/v11/configuring-npm/npmrc"
  - "https://yarnpkg.com/configuration/yarnrc"
  - "https://pnpm.io/settings/network"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=npm-yarn-proxy-configuration"
related:
  - "git-http-ssh-proxy-configuration"
  - "curl-proxy-configuration"
  - "wget-proxy-configuration"
  - "axios-nodejs-proxy-configuration"
---

npm talks to its registry over HTTPS, so the setting that matters is `https-proxy`. This one-off command sends a single install through a proxy without writing any file:

```bash
npm install left-pad --https-proxy="$NPM_PROXY_URL"
```

Here `NPM_PROXY_URL` holds something like `http://proxy.example.com:8080`. The scheme describes how npm reaches the proxy (plain HTTP to its port), not the registry; the registry connection is still TLS inside the tunnel. The same pattern works with a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=npm-yarn-proxy-configuration) static residential proxy, which supports HTTP and SOCKS5, as long as you use its HTTP port with npm.

## The three places npm reads a proxy

**Config keys.** `proxy` is used for `http://` requests and `https-proxy` for `https://` ones. `noproxy` takes domain suffixes that should bypass the proxy, as a comma-delimited string, and defaults to the `NO_PROXY` environment variable.

```bash
npm config set https-proxy "$NPM_PROXY_URL"
npm config set noproxy "localhost,127.0.0.1,.internal.example"
```

**Environment variables.** The docs say `HTTPS_PROXY`, `https_proxy`, `HTTP_PROXY` and `http_proxy` are honored when the config keys are unset, and any `npm_config_*` variable is read as a setting (for example `npm_config_https_proxy`). This is the cleanest option in CI, where nothing needs to be written to disk.

**`.npmrc` files.** npm reads a per-project file next to `package.json`, then `~/.npmrc`, then a global `$PREFIX/etc/npmrc` and a built-in file. Flags beat environment variables, which beat these files, and a user file beats the global one. To see what won, run `npm config ls -l` and look for the `proxy`, `https-proxy` and `noproxy` lines; a trailing comment such as `overridden by project` marks values that a higher-priority file replaced.

The registry is separate from the proxy. `registry` (default `https://registry.npmjs.org/`) says where packages live; the proxy only says how to get there. Setting a proxy does not change the registry, and a private registry on your own network usually belongs in `noproxy`.

## Keep credentials out of the repository

A project `.npmrc` is usually committed, so never paste `http://user:pass@...` into it. npm expands `${VARIABLE_NAME}` inside any `.npmrc`, so the committed file can hold only a reference:

```ini
https-proxy=${NPM_PROXY_URL}
```

The real value lives in the environment (a CI secret, or a shell profile with mode 600):

```bash
export NPM_PROXY_URL='http://user:p%40ss@proxy.example.com:8080'
```

Percent-encode `@`, `:`, `/` and `#` in the username and password, as in any URL. In a test against a local dummy proxy, npm decoded `p%40ss` correctly before sending Basic credentials. If the variable is unset, npm prints `invalid config https-proxy="${NPM_PROXY_URL}"` and `Must be full url with "http://"` instead of silently going direct, so you notice quickly. Note that `npm config get https-proxy` refuses with `The https-proxy option is protected, and cannot be retrieved in this way`, which is intentional because the value may contain a password.

## TLS: add your CA, do not turn checking off

If a corporate proxy re-signs HTTPS traffic, npm fails certificate validation. Point it at the issuing CA instead of disabling checks:

```bash
npm config set cafile /etc/ssl/certs/corp-root.pem
```

`cafile` accepts one file with several certificates; `ca` takes the PEM text itself. `strict-ssl` defaults to `true` and `npm config set strict-ssl false` removes the protection that keeps a stranger from impersonating the registry, so treat it as a last diagnostic step, never a fix to commit.

## Yarn and pnpm

**Yarn Berry (2 and later)** keeps settings in `.yarnrc.yml`, which must be valid YAML. It has its own keys and does not read npm's:

```yaml
httpProxy: "${YARN_PROXY_URL}"
httpsProxy: "${YARN_PROXY_URL}"
httpsCaFilePath: "./corp-root.pem"
```

`httpProxy` applies to `http:` URLs and `httpsProxy` to `https:` URLs. `${NAME}` reads an environment variable, and by default Yarn requires it to be set (`${NAME-fallback}` supplies a default). Avoid `enableStrictSsl: false` for the same reason as above.

**Yarn Classic (1.x)** is the legacy line. Its `yarn config` page documents `set`, `get`, `delete` and `list` but does not list proxy keys, so run `yarn config list` to see what your version exposes, or move to a current Yarn.

**pnpm** has `httpsProxy`, `httpProxy` and `noProxy`, set in `pnpm-workspace.yaml` or as `https-proxy` style keys in `.npmrc` (proxy, auth, registry and TLS settings are still read from `.npmrc`). If unset, pnpm falls back to the legacy `proxy` key and then `HTTPS_PROXY`. Its docs ask you to URL-encode credentials and not to encode the colon between user and password. `proxy=false` turns proxying off.

## Verify the traffic uses the proxy

Run a request that touches the registry with the proxy set, then check the proxy side:

```bash
npm ping --https-proxy="$NPM_PROXY_URL"
```

Against a local test proxy that logs requests, this showed `CONNECT registry.npmjs.org:443` with a `Proxy-Authorization: Basic` header, which is the proof the request left through the proxy. With a real endpoint, compare provider-side connection logs, or confirm the command fails when you point `NPM_PROXY_URL` at a closed port.

## Common errors

- **`npm error code E407` / `407 Proxy Authentication Required`.** The proxy was reached but rejected the credentials. Re-check the username and password, and the percent-encoding.
- **`npm warn invalid config https-proxy=... Must be full url with "http://"`.** The value is empty, unexpanded or missing its scheme.
- **Direct connection despite a proxy variable.** A project `.npmrc` or `--noproxy` entry may match the host. Run `npm config ls -l`.
- **A certificate verification error from npm.** The proxy or network may re-sign TLS. Supply `cafile`.

## Undo

```bash
npm config delete https-proxy
npm config delete proxy
unset NPM_PROXY_URL
```

Use `--location=project` on `npm config delete` to edit the project file instead of the user file. For a single command, pass `--noproxy` with the host list, or run without the variable. Pricing for the proxy plan itself is on the [ProxyJam pricing page](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=npm-yarn-proxy-configuration). For Git dependencies pulled by npm, see the [Git proxy guide](../git-http-ssh-proxy-configuration/).
