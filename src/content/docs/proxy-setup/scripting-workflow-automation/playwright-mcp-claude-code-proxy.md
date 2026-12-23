---
title: "Playwright MCP and Claude Code Proxy Setup"
description: "Add the Playwright MCP server to Claude Code and send its browser traffic through an HTTP or SOCKS5 proxy using launch flags and environment variables."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/playwright-mcp-claude-code-proxy"
primary_keyword: "playwright mcp claude code"
search_intent: "navigational"
last_reviewed: "2026-12-23"
sources:
  - "https://github.com/microsoft/playwright-mcp"
  - "https://docs.anthropic.com/en/docs/claude-code/mcp"
  - "https://playwright.dev/docs/network#proxy-configuration"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=playwright-mcp-claude-code-proxy"
related:
  - "playwright-browser-proxy-setup"
  - "model-context-protocol-server-basics"
  - "proxy-configuration-for-ai-agents"
---

Add `--proxy-server` (and optionally `--proxy-bypass`) to the Playwright MCP server's arguments in your MCP configuration. The setting applies to the browser the server launches, not to Claude Code.

Tested on 2026-12-23: @playwright/mcp 0.0.88 (node:26.15.1-trixie-slim), with the JSON arguments below driven over stdio, against a local authenticated test proxy. Claude Code itself and the `claude mcp` commands were not run.

Playwright MCP is Microsoft's Model Context Protocol server for browser automation. It exposes browser actions as MCP tools and feeds the agent an accessibility snapshot of the page instead of raw HTML or screenshots. In Claude Code, that lets the assistant open a page, inspect content, fill fields, and take screenshots without a custom script. Because Playwright launches a real browser, sending its traffic through a proxy requires configuring the server's browser launch, not Claude Code's own network settings.

## Prerequisites

You need Node.js 20 or newer, Claude Code installed and signed in, and access to the Playwright MCP package through `npx`. A proxy endpoint with host, port, and credentials if required completes the setup. For a stable session address, a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=playwright-mcp-claude-code-proxy) can be used like any other HTTP or SOCKS5 proxy. Confirm the proxy works with a simple curl request before involving the agent.

## Add the server to Claude Code

The quickest check is the CLI command from the Playwright MCP README:

```bash
claude mcp add playwright npx @playwright/mcp@latest
```

List configured servers to confirm it registered:

```bash
claude mcp list
```

Then start Claude Code and ask it to open a page. The first run may need to download a browser binary if Playwright has not been installed on the machine yet.

Project-specific configuration matters when you want the proxy to apply only to one repository. Claude Code supports a project-scoped `.mcp.json` file and local scope. Either use the CLI with the appropriate scope flag or edit the JSON configuration directly. A project `.mcp.json` entry with proxy options looks like this:

```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": [
        "@playwright/mcp@latest",
        "--proxy-server",
        "http://user:pass@proxy.example.com:8080",
        "--proxy-bypass",
        "localhost,127.0.0.1,.internal.example"
      ]
    }
  }
}
```

Do not commit real credentials. Prefer environment variable expansion or a local, gitignored configuration file, and generate the file from a secret manager in team setups.

## How the proxy flags work

Playwright MCP passes proxy settings to the browser it launches. The relevant CLI options are:

| Option | Environment variable | Purpose |
|---|---|---|
| `--proxy-server` | `PLAYWRIGHT_MCP_PROXY_SERVER` | Proxy URL, for example `http://host:3128`, `http://user:pass@host:3128`, or `socks5://host:8080` |
| `--proxy-bypass` | `PLAYWRIGHT_MCP_PROXY_BYPASS` | Comma-separated domains that connect directly, such as `.com` or `.internal.example` |

The `--proxy-server` value accepts credentials inline for HTTP proxies. Percent-encode passwords that contain `@`, `:`, `/`, or `#`. Since the argument appears in the process list and client configuration, an environment variable can be a better place for the proxy URL on shared machines. When the server starts a browser, Playwright maps these values to the browser launch proxy configuration.

Bypass patterns are matched against hostnames. Include loopback addresses and internal domains so local development servers and the agent's own tooling do not get routed externally. Avoid overly broad bypass patterns; `.com` would bypass almost every public site.

## Verify that the browser is using the proxy

Verification should happen inside the browser session, not just at the network layer. Ask Claude Code to navigate to an IP echo page such as `https://api.ipify.org` and read the result. Compare it with your direct address and with the address recorded for the proxy endpoint. If they match, the flag did not take effect or the destination matched a bypass rule.

Check the resolved configuration from the server itself if the client exposes a way to inspect startup logs. Playwright MCP also has a configuration tool behind the `config` capability that reports the final merged configuration after CLI options, environment variables, and config files are combined. Authentication problems surface as navigation errors, listed below.

A target returning `403` or `429` means the proxy route is working but the site rejected the request for another reason. Slow page loads often come from a distant proxy or a proxy that does not handle `CONNECT` well; increase navigation timeouts with `--timeout-navigation` if needed, but investigate the endpoint first.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `net::ERR_INVALID_AUTH_CREDENTIALS at https://api.ipify.org/` | The proxy wants a login and the URL has none. | Add the credentials to the proxy URL. |
| `net::ERR_HTTP_RESPONSE_CODE_FAILURE at https://api.ipify.org/` | Wrong password in the proxy URL. | Check and percent-encode it. |

## Practical operating notes

Playwright MCP keeps a persistent browser profile by default, stored per workspace. That means cookies and logged-in state persist between runs. If you change the proxy endpoint, old session cookies may no longer match the new address, so use `--isolated` for clean sessions or point `--user-data-dir` at a directory dedicated to the profile.

The server is not a security boundary. Its tools can navigate pages and interact with content, and the agent treats page content as untrusted input. Restrict its access with `--allowed-origins` and `--blocked-origins` where supported, avoid exposing sensitive local files, and review the tool calls before allowing state-changing actions. Do not use the setup to bypass site access controls; a proxy changes the exit network, not the target's terms.

Finally, keep the package version pinned for team reproducibility. Running `@latest` pulls new releases automatically and can change flags or default behavior. Pinning a version in `.mcp.json` makes proxy settings auditable and avoids surprise breakage in CI or shared development environments.
