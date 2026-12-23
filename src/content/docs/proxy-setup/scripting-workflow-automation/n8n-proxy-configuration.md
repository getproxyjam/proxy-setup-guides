---
title: "n8n Proxy Setup"
description: "Route n8n workflow HTTP requests through a proxy with environment variables, bypass internal hosts, and configure n8n behind a reverse proxy."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/n8n-proxy-configuration"
primary_keyword: "n8n proxy"
search_intent: "navigational"
last_reviewed: "2026-12-23"
sources:
  - "https://docs.n8n.io/deploy/host-n8n/configure-n8n/basic-configuration/use-environment-variables/deployment/"
  - "https://www.npmjs.com/package/proxy-from-env"
  - "https://docs.n8n.io/hosting/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=n8n-proxy-configuration"
related:
  - "proxy-configuration-for-ai-agents"
  - "http-402-payment-required-x402-l402"
---

To send n8n's outgoing requests through a proxy, set `HTTP_PROXY`, `HTTPS_PROXY` and `NO_PROXY` on the n8n process (and on workers in queue mode). Settings such as `N8N_PROXY_HOPS` are for the opposite direction, a reverse proxy in front of n8n.

Tested on 2026-12-23: n8n 3.7.4 (docker.n8n.io/n8nio/n8n:3.7.4), an HTTP Request node run with `n8n execute` using the variables below, against a local authenticated test proxy. Queue mode and the reverse proxy settings were not run.

The phrase "proxy in n8n" can mean two different things. It may mean sending HTTP requests that workflow nodes make out to external services through a proxy, or it may mean running the n8n editor and webhooks behind a reverse proxy such as Nginx or Traefik. Both are configured, but with different settings, and mixing them up produces confusing results. This guide separates the two and shows how to verify each.

## Outbound proxy for node traffic

Self-hosted n8n reads standard proxy environment variables and uses the `proxy-from-env` package to decide which one applies. The documented variables are:

| Variable | Applies to |
|---|---|
| `HTTP_PROXY` | Unencrypted HTTP requests from nodes |
| `HTTPS_PROXY` | TLS/encrypted HTTPS requests from nodes |
| `ALL_PROXY` | Both, used when the more specific variable is not set |
| `NO_PROXY` | Comma-separated hostnames or URLs that connect directly |

A typical Docker Compose service block looks like this:

```yaml
services:
  n8n:
    image: docker.n8n.io/n8nio/n8n
    ports:
      - "5678:5678"
    environment:
      - HTTP_PROXY=http://user:pass@proxy.example.com:8080
      - HTTPS_PROXY=http://user:pass@proxy.example.com:8080
      - NO_PROXY=localhost,127.0.0.1,.internal.example
    volumes:
      - n8n_data:/home/node/.n8n
volumes:
  n8n_data:
```

Use your actual image tag and deployment pattern if they differ. The important part is that the variables reach the n8n process itself, including workers in queue mode. If you run n8n in queue mode with separate worker containers, set the same proxy variables on the workers, because the workers execute the nodes and make the outbound requests. The main container handled editor traffic only in that setup.

One subtlety called out in the n8n documentation: `proxy-from-env` gives lowercase variables such as `http_proxy` precedence over uppercase variants when both exist. If a value seems ignored, inspect the full environment of the container, including variables injected by the base image or orchestration platform, and remove conflicting entries.

`NO_PROXY` deserves real thought. Requests to internal APIs, webhook receivers on the local network, and the database used by n8n itself should not travel through an external proxy. A leading dot matches subdomains in most implementations, so `.internal.example` covers `api.internal.example` and similar hosts. Keep loopback and the Docker service names used in your workflows on the bypass list.

## Choosing an endpoint

A workflow that calls a partner API on a schedule and depends on a stable source address can use one static residential endpoint, for example a ProxyJam static residential proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=n8n-proxy-configuration). Bandwidth-heavy workflows that pull many public pages may be better served by a pool, but n8n's process-level variables describe one proxy URL at a time. To use different endpoints per workflow, handle the proxy inside an HTTP Request node's own configuration where supported, or call a small Code node or sub-workflow that selects an endpoint per tenant. Keep credentials in n8n's credential store or environment, not in node parameters visible to all editors.

## Verifying outbound routing

Build a small workflow with an HTTP Request node that calls an IP echo endpoint such as `https://api.ipify.org?format=json`. Execute it manually and compare the returned address with your direct address and with the address shown for your proxy endpoint. If it matches your direct address, the environment variable is not reaching the process, the variable precedence is picking a different value, or the host matches `NO_PROXY`.

To isolate proxy authentication from target errors, read the response status carefully. With wrong proxy credentials, the node error can read only "Your request is invalid or could not be processed by the service"; look for status `407` in the error details or the log. A `403` or `429` comes from the destination. Enable node logging or include the HTTP status and error message in an error workflow so failures are visible without reading container logs.

Restart or recreate the container after changing environment variables. Editing a `.env` file on disk does not affect a running container until it is recreated. Confirm with `docker compose config` and inspect the running process environment if needed.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `AxiosError: Request failed with status code 407` | The proxy rejected the credentials. | Fix the login in the proxy variables and recreate the container. |
| `Error: connect ECONNREFUSED ...:8081` (node message: `The service refused the connection - perhaps it is offline`) | Wrong proxy port, or the proxy is down. | Check the URL. |
| `Error: getaddrinfo EAI_AGAIN api.ipify.org` | The request went direct (here because `NO_PROXY` listed the host) and the name did not resolve. | Check `NO_PROXY` and variable precedence. |

## n8n behind a reverse proxy

The inbound case is unrelated to outbound HTTP. When n8n runs behind Nginx, Caddy, Traefik, or a cloud load balancer, n8n needs to know its public address and how many proxy hops sit in front of it. The relevant deployment variables include:

- `N8N_HOST` and `N8N_PROTOCOL` to describe the public hostname and scheme.
- `N8N_PORT` for the listening port inside the container.
- `N8N_PROXY_HOPS` for the number of reverse proxies in front of n8n.
- `N8N_EDITOR_BASE_URL` for the public editor URL used in links and redirects.

When a reverse proxy terminates TLS, forward the original scheme and host with the usual headers, for example `X-Forwarded-Proto` and `X-Forwarded-Host`, and make sure the proxy is configured to pass them. Set `N8N_PROXY_HOPS` to the number of trusted hops so client IP and protocol are read from forwarded headers correctly. Setting it higher than the actual number of proxies can let clients spoof their address, so match your topology.

If n8n is served under a subpath via `N8N_PATH`, combine it carefully with a reverse proxy. The n8n documentation notes that `N8N_PATH` with a reverse proxy can cause navigation problems and recommends a dedicated subdomain or using the path only without a reverse proxy. A subdomain such as `n8n.example.com` is the simpler deployment.

## Keep the two layers independent

Outbound proxy variables affect node requests; `N8N_PROXY_HOPS` and the base URL variables affect how n8n presents itself to browsers. Changing one does not imply the other. Document both in your deployment manifest, store credentials in a secret mechanism, and retest the IP echo workflow and the editor login after any change to either layer.
