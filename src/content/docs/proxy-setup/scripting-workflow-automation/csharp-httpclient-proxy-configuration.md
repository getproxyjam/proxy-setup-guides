---
title: "C# HttpClient Proxy: WebProxy, Credentials, SOCKS5"
description: "Route .NET HttpClient through an HTTP or SOCKS5 proxy with WebProxy and NetworkCredential, use env vars, reuse handlers, set timeouts, and verify the IP."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/csharp-httpclient-proxy-configuration"
primary_keyword: "c# httpclient proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://learn.microsoft.com/en-us/dotnet/api/system.net.http.httpclient.defaultproxy"
  - "https://learn.microsoft.com/en-us/dotnet/api/system.net.http.httpclienthandler.proxy"
  - "https://learn.microsoft.com/en-us/dotnet/api/system.net.webproxy"
  - "https://learn.microsoft.com/en-us/dotnet/fundamentals/networking/http/httpclient-guidelines"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=csharp-httpclient-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "python-proxy-configuration-socks-http"
  - "axios-nodejs-proxy-configuration"
  - "embedding-proxy-in-application-code"
---

In .NET you attach a proxy to the handler underneath `HttpClient`, not to the client itself. Create a `WebProxy`, give it a `NetworkCredential`, assign it to `SocketsHttpHandler.Proxy`, and build one client from that handler. This top-level program (`dotnet run`) prints the exit IP and keeps the password in an environment variable:

```csharp
using System.Net;

var proxy = new WebProxy(new Uri("http://proxy.example.com:8080"))
{
    Credentials = new NetworkCredential(
        Environment.GetEnvironmentVariable("PROXY_USER"),
        Environment.GetEnvironmentVariable("PROXY_PASS"))
};

var handler = new SocketsHttpHandler
{
    Proxy = proxy,
    UseProxy = true,
    PooledConnectionLifetime = TimeSpan.FromMinutes(15),
    ConnectTimeout = TimeSpan.FromSeconds(10)
};

using var client = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(30) };
Console.WriteLine(await client.GetStringAsync("https://api.ipify.org"));
```

Set the variables first with `export PROXY_USER=...` and `read -rs PROXY_PASS && export PROXY_PASS` (PowerShell: `$env:PROXY_PASS = Read-Host`), then run `dotnet run`. The printed address should be your proxy's exit IP, for instance one from a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=csharp-httpclient-proxy-configuration) static residential proxy. ProxyJam static residential proxies support HTTP and SOCKS5, so both URI schemes below apply.

Tested on 2026-12-23: .NET SDK 10.0.405 (mcr.microsoft.com/dotnet/sdk:10.0), against a local authenticated test proxy.

## The handler decides, not the client

`HttpClientHandler.Proxy` identifies the `WebProxy` used for requests. If you set it, those settings override the machine or application configuration. If you leave it unset, the handler falls back to inherited system settings, and with none present the request goes straight out. The same idea holds for `SocketsHttpHandler`, which is the implementation behind `HttpClient` on modern .NET. `UseProxy` is the on/off switch: set it to `false` to ignore every proxy source. Local destinations (flat names without dots, loopback addresses, or addresses assigned to the machine) bypass the proxy automatically.

## Environment variables and DefaultProxy

When you assign no proxy, every `HttpClient` uses `HttpClient.DefaultProxy`. On Windows and macOS it reads proxy configuration from environment variables or, failing that, system settings. On Linux it reads the environment, and if nothing is defined it bypasses all addresses. The variables are:

- `HTTP_PROXY` for HTTP requests and `HTTPS_PROXY` for HTTPS requests.
- `ALL_PROXY` as the fallback when either of those is missing.
- `NO_PROXY`, a comma-separated host list. Asterisks are not supported. A leading dot matters: `.example.com` matches `www.example.com` but not `example.com`, and `example.com` without the dot does not match `www.example.com`.

Where variable names are case-sensitive, lowercase is checked first. A value can be a host with optional port or a URL; without a scheme, `http` is assumed, and an `http://user:pass@host:port` form carries credentials. That is convenient for containers, but the secret then sits in the process environment, so prefer an explicit `WebProxy` plus a secret store in production code.

## SOCKS5 in .NET 6 and later

The `DefaultProxy` documentation lists `http`, `https`, `socks4`, `socks4a`, and `socks5` schemes, with the form `socks5://[username:password@]hostname[:port]`. The password is ignored for `socks4` and `socks4a`, since those protocols have no password authentication. Pointing a `WebProxy` at a `socks5://` address follows the same pattern as HTTP:

```csharp
var proxy = new WebProxy(new Uri("socks5://proxy.example.com:1080"))
{
    Credentials = new NetworkCredential(
        Environment.GetEnvironmentVariable("PROXY_USER"),
        Environment.GetEnvironmentVariable("PROXY_PASS"))
};
```

SOCKS support needs .NET 6 or later; on .NET Framework use an HTTP proxy port. Check your target framework before filing a bug.

## Reuse handlers, do not recreate them

Each `HttpClient` owns a connection pool through its handler. Microsoft's guidance is to use either a long-lived client with `PooledConnectionLifetime` set, or short-lived clients made by `IHttpClientFactory`. Creating and disposing a client per request wastes connections and can exhaust ports. Using more than one instance is expected when you need multiple proxies, since the proxy belongs to the handler.

With the factory, set the proxy on the primary handler:

```csharp
builder.Services.AddHttpClient("proxied")
    .ConfigurePrimaryHttpMessageHandler(() => new SocketsHttpHandler
    {
        Proxy = proxy,
        PooledConnectionLifetime = TimeSpan.FromMinutes(15)
    });
```

The factory pools handlers and recycles them when their lifetime expires. If your code depends on cookies, the guidance warns that this sharing and recycling can leak or lose them, so prefer a single long-lived client there.

## Timeouts

`HttpClient.Timeout` caps a whole request. `SocketsHttpHandler.ConnectTimeout` limits connection setup, which includes reaching the proxy. When the client timeout elapses you get a `TaskCanceledException`; pass a `CancellationToken` to distinguish your own cancellation from a timeout. Choose values that fit your proxy's latency instead of leaving the defaults.

## Verify the exit IP

Run the program twice, once with `UseProxy = false` and once with the proxy, and compare the two addresses. An IP echo confirms the route only; it says nothing about how a target site treats that address.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `The proxy tunnel request to proxy 'http://proxy.example.com:8080/' failed with status code '407'` | The proxy rejected the `CONNECT` login. A plain `http://` target returns status 407 with no exception. | Check the credentials on the `WebProxy` you assigned. |
| `Connection refused (proxy.example.com:8081)` | Nothing is listening on that port. | Check the port; HTTP and SOCKS5 usually differ. |
| `The SSL connection could not be established, see inner exception.` | `https://` proxy URI on a plain HTTP port. | Use `http://`. |
| `An error occurred while sending the request.` with inner `The response ended prematurely. (ResponseEnded)` | `http://` URI pointed at a SOCKS5 port. | Use `socks5://` or the HTTP port. |
| `An error occurred while establishing a connection to the proxy tunnel.` with inner `Failed to authenticate with the SOCKS server.` | Wrong SOCKS5 login. | Check the username and password. |
| `The request was canceled due to the configured HttpClient.Timeout of ... seconds elapsing.` | The proxy did not answer in time (tested with `socks5://` on an HTTP port). | Check the scheme and port, then the timeout. |
| Requests skip the proxy | The host matches `NO_PROXY`, it is a local address, `UseProxy` is false, or on Linux no variable is defined. | Set `Proxy` on the handler. |
| A SOCKS URI is not accepted | SOCKS needs .NET 6 or later. | Upgrade, or use the HTTP port. |

Keep traffic within each site's terms. A proxy does not guarantee access, anonymity, or a particular result.
