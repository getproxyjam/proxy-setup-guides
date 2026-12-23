---
title: "Postman Proxy Setup: Authentication and Bypass"
description: "Configure a custom HTTP or SOCKS proxy in the Postman desktop app, handle authentication, respect environment variables, and verify the exit IP."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/postman-proxy-configuration"
primary_keyword: "postman proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://learning.postman.com/docs/getting-started/installation/proxy"
  - "https://learning.postman.com/docs/getting-started/installation/settings/settings-overview"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=postman-proxy-configuration"
related:
  - "http-402-payment-required-x402-l402"
  - "python-json-dumps-proxy-payloads"
  - "embedding-proxy-in-application-code"
---

Postman's desktop app has its own proxy settings for requests sent from the request builder. By default it uses the proxy configured in your operating system, but you can point it at a custom HTTP or SOCKS proxy, add basic authentication, exclude hosts, or make it respect environment variables. Knowing which of those layers is active explains most "why is Postman not using my proxy" questions.

## Open the proxy settings

In the Postman desktop app, press Ctrl+Comma on Windows and Linux (Command+Comma on macOS), or use the gear icon in the header, then switch to the **Proxy** tab of the Settings window. You can do this without an account: choose **Continue without an account**, then **Open Lightweight API Client**.

The Proxy tab has two parts: default proxy configuration for the proxy the system already uses, and proxy configuration for sending requests. The default configuration only needs attention when your system proxy requires basic authentication. Turn on the checkbox for "This proxy requires authentication", enter the username and password, save, and restart Postman.

## Use the system proxy or a custom proxy

Under **Proxy configurations for sending requests** you choose between the system proxy and a custom proxy. To use the system proxy, tick **Use the system proxy** and leave the custom configuration off. An optional checkbox under it lets Postman respect `HTTP_PROXY`, `HTTPS_PROXY`, and `NO_PROXY` environment variables. If both the system proxy and the custom proxy are enabled, Postman uses the custom proxy.

For a custom proxy, turn on **Add a custom proxy configuration** and fill in:

- **Proxy Type**: tick HTTP, HTTPS, or both. These are the kinds of request that use the proxy, and both are ticked by default.
- **Proxy Server**: enter only the hostname or IP address, and the port in the separate field. Do not include `http://` or `socks5://` before the host. If your version shows a protocol dropdown here, choose the protocol of the proxy listener.
- **Proxy Auth**: turn this on for basic authentication and enter the **Username** and **Password**.
- **Proxy Bypass**: a comma-separated list of hosts that should skip the custom proxy.

![Postman Settings, Proxy tab with a custom proxy configuration for server 203.0.113.10 port 8080, Proxy Auth on, user proxy_user and a masked password](../../../../assets/screenshots/desktop-postman-proxy-settings.png)

Postman's documentation lists HTTP, SOCKS5, SOCKS5H, SOCKS4, and SOCKS4A for the protocol dropdown, and says a SOCKS proxy carries only HTTP and HTTPS requests. In our test of the Lightweight API Client (Postman 12.42.3 on Linux, no account) the Proxy tab had no dropdown and no SOCKS option, as in the screenshot. If yours looks the same, use the HTTP listener of your endpoint.

For a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=postman-proxy-configuration), select HTTP if you were given an HTTP proxy host and port, enter the host and port without a scheme, and enable proxy auth with the credentials from the dashboard. A static endpoint is a good fit for API testing where you want stable results across repeated runs and saved examples.

## Choose deliberate bypass entries

The bypass list is where subtle bugs come from. It accepts comma-separated hostnames, and wildcard patterns such as `*.example.com` cover subdomains. Requests to matching hosts connect directly even while the custom proxy is on.

Keep the list short and purposeful:

- `localhost` and `127.0.0.1` for local mock servers and development APIs.
- Internal hostnames that should never leave your network.
- An identity provider or token endpoint that is expected to see your usual address, if your test targets are regional but authentication is not.

Postman notes that these proxy settings apply to requests you send from the builder and not to Postman's own online services. A request to a host on the bypass list returning your direct IP is the bypass working as designed, not a proxy failure.

## Environment variables and desktop versus web

Troubleshooting the Postman documentation highlights a common surprise: if `http_proxy`, `https_proxy`, `HTTP_PROXY`, or `HTTPS_PROXY` are set in your shell or operating system, Postman may use the system proxy and ignore the settings in the app. On macOS and Linux, launching Postman from a wrapper script that clears those variables isolates it from shell-level proxy configuration. On Windows, a batch file can set the variables to empty before starting the executable, or set them to a specific proxy URL if you want environment-based configuration.

The Postman web app cannot configure the default proxy. Use the system proxy or a custom proxy in the web app, or switch to the desktop app when you need the full proxy settings and authentication options.

## Verify the route

Create a simple GET request to an IP echo endpoint such as `https://api.ipify.org?format=json` and send it. Compare the returned address with your direct address and the address assigned to your proxy endpoint. If it matches the direct address, check three things in order: whether a custom proxy toggle is actually on, whether the host is in the bypass list, and whether environment variables are overriding the app setting.

If authentication fails, confirm that **Proxy Auth** is on and that the password has no trailing space copied from the dashboard. With a wrong password, an `http://` request returns `407 Proxy Authentication Required` as its response. An `https://` request shows **Could not send request** with `SSL Error: undefined` instead, so do not start by turning off certificate verification: open the Console and check the proxy login first. Postman also notes there that requests through a proxy are sent over HTTP/1.x. A target `401`, `403`, or `429` is a response from the destination API, not the proxy.

For HTTPS requests, the proxy typically receives a `CONNECT` tunnel request and cannot read the encrypted API body. If a corporate TLS-inspecting proxy sits on the path, Postman may need its certificate trusted in the operating system or in Postman's certificate settings. Do not disable SSL certificate verification as a permanent workaround; fix the trust chain or use an endpoint without interception.

Tested on 2026-12-23: Postman 12.42.3 (Lightweight API Client, no account) on Linux, against a local authenticated test proxy. The test covered the custom proxy with authentication and a wrong password, not the system proxy, the bypass list, environment variables, Windows or macOS.

## When to script instead

Postman is good for exploring and saving requests. If you need repeatable checks in CI, export the request into a script or run the collection with Postman CLI or Newman, where proxy configuration comes from environment variables or runner options rather than the app's settings window. Keep credentials in environment files or a secret manager, never in a shared collection. And remember that proxies change the network path, not the API's terms of use or rate limits; test against endpoints you are permitted to access at a reasonable pace.
