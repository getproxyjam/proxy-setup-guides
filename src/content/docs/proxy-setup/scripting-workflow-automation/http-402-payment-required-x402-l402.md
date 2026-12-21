---
title: "HTTP 402 Payment Required: x402 and L402"
description: "Understand HTTP 402 responses, how x402 and L402 machine payment protocols use them, and how to debug payment challenges that pass through a proxy."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/http-402-payment-required-x402-l402"
primary_keyword: "http 402 payment required"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.rfc-editor.org/rfc/rfc9110#name-402-payment-required"
  - "https://www.x402.org/"
  - "https://docs.lightning.engineering/the-lightning-network/l402"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=http-402-payment-required-x402-l402"
related:
  - "embedding-proxy-in-application-code"
  - "proxy-configuration-for-ai-agents"
---

HTTP status code `402 Payment Required` has an unusual history. It was reserved in early HTTP specifications for future payment schemes and left mostly undefined for decades. In scripted workflows it now appears for a concrete reason: paid APIs and machine-to-machine payment protocols use `402` to tell a client that the request was understood but requires payment before a resource is released. Two protocols that build on this code are x402 and L402.

## What a 402 response means in practice

A `402` response is not an error in the transport sense. It is a challenge. The server typically includes a body or headers describing what payment it accepts, and the client is expected to pay or obtain proof of payment, then retry the request with that proof attached.

That makes `402` different from other codes you may see in automation:

- `401 Unauthorized` means credentials are missing or invalid for the target service.
- `403 Forbidden` means the server understood the request and refuses it, often because of policy.
- `407 Proxy Authentication Required` comes from the proxy itself, not the origin. It includes `Proxy-Authenticate`, not `WWW-Authenticate`.
- `429 Too Many Requests` signals rate limiting and usually comes with `Retry-After`.

Keep the distinction clear when reading logs. A `402` produced by the origin means the request reached the server and the payment layer answered; it is not a proxy failure.

## x402

x402 is an open protocol that uses HTTP `402` to make paid API calls payable by software. A resource server responds to an unpaid request with `402` and a machine-readable description of payment requirements. In the common flow, that body is JSON containing a protocol version and a list of accepted payment options, with fields describing the network, asset, amount, recipient address, and timing constraints.

The client selects an option, constructs and signs a payment payload with a wallet, and retries the request with that payload in a request header. A facilitator service verifies and settles the payment, and the resource server returns the requested content, often with a response header containing settlement details. Exact header names and payload schemas have evolved between protocol revisions, so always read the `402` body and the server's documentation instead of hardcoding one header format.

For automation, x402 turns a paid endpoint into a request-and-retry loop. The client should inspect the `402` response, check that the requested amount and asset match an allowlist, respect the maximum amount configured by the operator, and only then sign. Blindly paying any `402` is a good way to overspend or to be tricked by a compromised server.

## L402

L402, formerly discussed as LSAT (Lightning Service Authentication Token), is a protocol from Lightning Labs that combines a macaroon bearer token with a Lightning Network payment. When a client requests a protected resource without a token, the server responds with `402` and a `WWW-Authenticate` header specifying the scheme and parameters, including a macaroon and a Lightning invoice.

The client pays the invoice, obtains the payment preimage, and retries the request with an `Authorization` header carrying the macaroon and preimage:

```
Authorization: L402 <macaroon>:<preimage>
```

The server verifies that the preimage matches the invoice and that the macaroon grants the requested access. Some implementations issue a new token or extend access after payment. The macaroon can carry caveats and is designed to be attenuated, so a client can prove payment without exposing a reusable long-lived API key. As with x402, header formatting and token lifetimes depend on the implementation in front of you.

## Why this matters behind a proxy

When an automated client talks to a paid endpoint through an HTTP or SOCKS5 proxy, the payment exchange is ordinary HTTPS traffic inside the tunnel. A well-behaved proxy forwards the `402` response and the retry request untouched. If you see payment failures only when a proxy is enabled, check these areas:

1. **Header preservation.** Confirm the proxy does not strip custom authorization or payment headers, and that your client sends them on the retry request. Some debug tools redact headers by default.
2. **Body buffering and retries.** A proxy or gateway that retries non-idempotent `POST` requests on timeouts can charge the client twice. Use an idempotency key if the payment endpoint supports one, and disable automatic retry of payment submissions in the proxy.
3. **Response buffering.** Streaming responses and server-sent events may stall behind a proxy that buffers until the connection closes. Raise or disable buffering for paid streaming endpoints.
4. **TLS inspection.** An interception proxy may be unable to validate or may alter headers if it misconfigures the connection. Test without interception first.
5. **Client library behavior.** Many HTTP clients follow redirects and change methods on `301` or `302`. Ensure the retry after `402` is a fresh request with the same method and body, not a redirected `GET`.

## Verify and debug safely

Reproduce the exchange with a minimal script before adding it to an agent or scheduler. Log the status code, the payment challenge fields, and the final status without logging wallet keys or preimages. Use a test network or small limits first. Set hard spending caps in configuration and refuse challenges whose amount, asset, or recipient does not match expectations.

Run an IP check through the same proxy configuration to confirm egress. If the challenge requires allowlisting or a specific origin, the proxy's exit address from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=http-402-payment-required-x402-l402) is the address the server sees. When a paid request succeeds directly but fails through the proxy, capture both request and response headers with a local echo service and compare them. The fix is usually a stripped header, a retried POST, or a timeout set too low for wallet signing and settlement.
