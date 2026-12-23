---
title: "Routing AI Agent Traffic Through a Proxy: Tools, Sandboxes, and Egress Control"
description: "Configure proxy egress for AI agents and their tools, understand how environment variables propagate, and verify which address an agent actually uses."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/proxy-configuration-for-ai-agents"
primary_keyword: "proxy for ai agents"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://modelcontextprotocol.io/docs/learn/architecture"
  - "https://www.python-httpx.org/advanced/proxies/"
  - "https://docs.anthropic.com/en/docs/build-with-claude/tool-use/overview"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxy-configuration-for-ai-agents"
related:
  - "model-context-protocol-server-basics"
  - "playwright-mcp-claude-code-proxy"
  - "embedding-proxy-in-application-code"
---

Set the proxy where each process starts: pass it to the HTTP client in your own code, and put `HTTPS_PROXY` and `NO_PROXY` in the `env` block of every MCP server that should use it. Then verify each path separately.

Tested on 2026-12-23: HTTPX 0.29.0 and mcp-server-fetch 2026.12.18 on Python 3.14.11 (python:3.14.11-slim), against a local authenticated test proxy.

AI agents rarely make a single network request. They call model APIs, run tools, fetch pages, query databases through MCP servers, and occasionally write and execute code. Each of those paths can use a different HTTP client, so a proxy setting applied in one place does not automatically cover the rest. The practical goal is to decide which agent traffic should leave through which network path, apply the setting where processes actually start, and verify the result.

## Map the traffic first

Before configuring anything, list the outbound connections in your agent setup:

- Model API calls made by the agent framework or SDK.
- Tool calls executed inside the agent process, for example an HTTP fetch tool.
- MCP servers launched as child processes, each with its own HTTP stack.
- Browser automation tools such as Playwright, which launch a separate browser process.
- Code execution sandboxes that may have their own network policy.

If the goal is to route a specific tool through a residential address, configure that tool. If the goal is to send all external traffic from a container through a single egress, set the proxy at the container or process environment level, and add exclusions for internal services and model endpoints that should not be proxied.

## Environment variables and process inheritance

Most Python and Node HTTP clients honor `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, and `NO_PROXY` when they initialize. In Python, `requests` and `httpx` read these variables by default, with lowercase variants generally taking precedence. That makes environment variables convenient: a wrapper script that exports them before starting the agent covers SDK calls and child MCP processes in one step.

This inheritance is also the main pitfall. An MCP server started by an agent inherits the environment given to its launch command. If the client strips or overrides the environment, the server connects directly. Some clients let you define an `env` block per server; put the proxy variables there explicitly rather than relying on the parent shell. Avoid putting credentials in a command line argument where process listings can see them; prefer environment variables or a secrets file.

Set `NO_PROXY` for loopback and internal hosts such as `localhost,127.0.0.1,.internal.example`. Otherwise health checks, local model servers, and inter-service calls get sent to the proxy and fail or leak metadata to an external host.

## Model API and SDK calls

Python SDKs built on `httpx` accept a client or transport with an explicit proxy. For example:

```python
import os, httpx

client = httpx.Client(
    proxy=os.environ["AGENT_PROXY_URL"],
    timeout=httpx.Timeout(60.0, connect=10.0),
)
```

Streaming responses need a longer read timeout than a short request, but the connect timeout should stay short so a dead proxy fails fast. Because model calls are often the largest share of latency, many teams intentionally send SDK traffic direct and proxy only tool traffic. There is no universal right answer; write the choice down so the next person does not have to infer it from environment variables.

If your framework builds its own client, check whether it exposes an `http_client` parameter or honors environment variables. Monkey-patching module internals is fragile and breaks on upgrades.

## Agent tools and MCP servers

An MCP server is often a small standalone process. Its documentation usually states how to configure a proxy. For an HTTP-based server or an SDK-based server, standard proxy environment variables may be enough. For a browser-based server, proxy settings are usually launch flags or tool-specific options, because the browser is a separate process that may not read the same variables.

When you add a server to a client configuration, include the environment in the server entry. For example, a JSON config might look like:

```json
{
  "mcpServers": {
    "fetch": {
      "command": "uvx",
      "args": ["mcp-server-fetch"],
      "env": {
        "HTTPS_PROXY": "http://user:pass@proxy.example.com:8080",
        "NO_PROXY": "localhost,127.0.0.1"
      }
    }
  }
}
```

Use placeholders in documentation and inject real values from your secret store when generating the config. Do not commit a config that contains live credentials.

## Sandboxes and least privilege

Agents that execute generated code need stronger boundaries than a proxy variable. A sandbox should not be able to reach the host network arbitrarily, should not read the proxy credentials directly if it does not need them, and should have resource and time limits. Where the sandbox reuses the host proxy, ensure its tool calls are logged by destination host and status code, not by full request body, so tokens and personal data are not persisted.

A static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxy-configuration-for-ai-agents) can be useful for an agent that inspects a public site and needs a stable address across a multi-step session. It does not make the agent anonymous or exempt from rate limits. Keep per-domain concurrency low, honor `robots.txt` and terms of service, and add human approval for actions that change state on external services.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `httpx.ProxyError: 407 Proxy Authentication Required` | Rejected credentials in the HTTPX client. | Check the proxy URL and stop retrying. |
| `httpx.ConnectError: [Errno 111] Connection refused` | Wrong proxy port. | Check host and port. |
| A tool connects directly while the SDK uses the proxy | The child process did not get the variables. | Set them in that server's `env` block. |

## Verify the route and handle failures

Add a verification tool the agent can call or an operator can run: request an IP echo endpoint through the same client stack and compare the answer with the expected endpoint address. For browser-based tools, load the echo page in the browser and read the visible address, because the browser may bypass the proxy for some destinations via its bypass list.

Classify failures explicitly. A `407` means proxy authentication failed. A `403` or `429` from a target usually concerns the destination. A connect timeout may indicate an unreachable proxy or a blocked port. Log the proxy host and port, the tool name, and the status code, and terminate the run when authentication fails rather than retrying and consuming quota.

Finally, treat the proxy as one layer of a broader egress policy. Combine allowlists, TLS verification, scoped credentials, and audit logs. If a credential leaks, rotating the proxy password and the target API keys should be quick; designing for rotation from the start makes that possible.
