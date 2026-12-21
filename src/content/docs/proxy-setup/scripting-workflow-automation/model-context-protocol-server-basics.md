---
title: "What Is an MCP Server? Basics and Setup"
description: "Understand MCP hosts, clients, servers, transports, and tools, plus how to install a server safely and connect it through your network."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/model-context-protocol-server-basics"
primary_keyword: "what is an mcp server"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://proxyjam.com/mcp/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=model-context-protocol-server-basics"
  - "https://modelcontextprotocol.io/docs/learn/architecture"
  - "https://modelcontextprotocol.io/specification/2025-06-18"
  - "https://modelcontextprotocol.io/docs/learn/server-concepts"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=model-context-protocol-server-basics"
related:
  - "proxy-configuration-for-ai-agents"
  - "playwright-mcp-claude-code-proxy"
  - "embedding-proxy-in-application-code"
---

The Model Context Protocol (MCP) is an open standard that lets an AI application connect to external data and actions through a consistent interface. An MCP server is the program that exposes those capabilities. Instead of every AI client writing a custom integration for a database, issue tracker, or browser, the client speaks MCP and the server translates MCP calls into whatever the underlying system understands.

## The three roles

MCP defines three participants:

- **Host**: the application the user interacts with, such as a coding assistant or desktop chat app. The host decides which servers to connect to and enforces permissions.
- **Client**: a protocol connection maintained by the host for one server. If a host connects to three servers, it runs three clients.
- **Server**: a process or remote service that offers tools, resources, and prompts.

The protocol between client and server is JSON-RPC 2.0. Messages include a method name, optional parameters, and an identifier so responses can be matched to requests. The host can combine multiple servers in one conversation without the model needing to know each server's private API.

## What a server can expose

Servers typically offer three kinds of primitives, though not every server uses all of them.

**Tools** are callable functions the model can invoke, with a JSON Schema describing inputs. Examples include querying a database, creating a file, or navigating a web page. Tools can change state, so clients usually ask the user for approval before running one, and the server should validate every argument rather than trusting the model.

**Resources** are readable context identified by a URI, such as a document, a configuration file, or a record. They resemble GET endpoints and are meant to be loaded into the model's context with user or client control.

**Prompts** are reusable templates that a user can select, often with arguments, to start a task in a consistent way.

Servers can also advertise capabilities during initialization, such as whether they support tool list changes or logging. The client uses this negotiation to decide what to enable.

## Transports: how the connection is carried

The two common transports are standard input/output (stdio) and Streamable HTTP.

With stdio, the host launches the server as a child process and exchanges JSON-RPC messages over stdin and stdout. This is typical for local tools installed with `npx` or `uvx`. Logging must go to stderr, because anything written to stdout corrupts the protocol stream.

With Streamable HTTP, the server listens on a URL and clients send HTTP POST requests, optionally upgrading to a server-sent event stream for multiple messages. This transport suits shared or remote servers. Older implementations may still use the HTTP+SSE transport from an earlier specification revision, so check the server's documentation if a client fails to connect.

For stdio servers, the host controls the environment of the child process. That is useful for passing API keys and proxy variables, and it is also a risk if a malicious server configuration can read unrelated secrets. Review server configuration before running it.

## A minimal configuration

Most clients accept a JSON configuration that names the server and how to start it. A typical local server entry looks like this:

```json
{
  "mcpServers": {
    "example": {
      "command": "npx",
      "args": ["-y", "@example/mcp-server"],
      "env": {
        "EXAMPLE_API_KEY": "replace-me"
      }
    }
  }
}
```

The exact file location and schema vary by host. Some clients provide a command to add a server, which updates the configuration for you. If a server offers an HTTP endpoint instead, the entry contains a URL and possibly authentication headers.

Several SDKs exist for writing servers in Python, TypeScript, and other languages. A minimal server registers a tool name, a description, an input schema, and a handler that returns content blocks. The SDK manages the JSON-RPC handshake and transport details.

## Where proxies enter the picture

MCP itself does not specify proxy configuration. Whether traffic uses a proxy depends on what the server does and how the host starts it.

- A local stdio server that calls an external HTTP API will typically honor standard proxy environment variables in its language runtime, or expose its own proxy option.
- A remote HTTP MCP server is reached by the host's HTTP client, which may use a system proxy, an application setting, or environment variables.
- A server that drives a browser launches a separate browser process, so its proxy must be configured through that tool's launch options rather than through the server's environment alone.

If you need requests to leave through a fixed static residential address, for example to automate a partner portal from an agent workflow, an endpoint from [ProxyJam's ISP proxies](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=model-context-protocol-server-basics) can be supplied to the relevant HTTP client or browser launch configuration. Keep proxy credentials in environment variables or a secret manager and exclude internal hosts with `NO_PROXY`.

## Security and operational advice

MCP expands what an agent can do, so treat each server as software with real privileges. Prefer official or well-maintained servers, pin versions instead of always pulling the latest release, and run untrusted servers in a container or separate user account with limited filesystem access.

Review tool descriptions and outputs as untrusted input. Prompt injection can arrive through a page the server fetches or a record it reads, and a tool result should never be able to grant itself new permissions. Keep human confirmation on destructive or external-facing actions.

For remote servers, require TLS and authentication, and restrict network exposure. Log tool calls at the server or host with arguments redacted where necessary. Monitor for repeated failures or unexpected destinations.

To debug a broken connection, confirm the process starts, check stderr for startup errors, and verify the client's configured command and arguments. For HTTP transport, check the URL, port, and whether a proxy or firewall sits between client and server. A small test call to the server's tools is usually faster than reading host logs first.
