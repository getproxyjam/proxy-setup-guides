---
title: "WinGate Proxy Server on Windows: Gateway Setup"
description: "WinGate is a Windows proxy server and gateway. Learn how clients connect, how its upstream proxy option works, and how to avoid an open proxy."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/wingate-windows-proxy-server-setup"
primary_keyword: "wingate proxy"
search_intent: "navigational"
last_reviewed: "2026-12-21"
sources:
  - "https://www.wingate.com/"
  - "https://help.qbik.com/index.php?topic_id=7"
  - "https://help.qbik.com/index.php?topic_id=29"
  - "https://help.qbik.com/index.php?topic_id=314"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=wingate-windows-proxy-server-setup"
related:
  - "windows-system-proxy-setup"
  - "proxifier-proxy-rules-dns-setup"
  - "proxycap-proxy-rules-setup"
  - "socks5-proxy-configuration-fields"
---

**WinGate** is a Windows application from Qbik that turns one Windows machine into the internet gateway for a network. It is a proxy **server**, not a client: other computers point their proxy settings at it, and it forwards their traffic. If you want to push one PC's own traffic through a remote proxy, you need a client tool instead, such as [Proxifier](../proxifier-proxy-rules-dns-setup/) or the [Windows system proxy settings](../../desktop-mobile-setup/windows-system-proxy-setup/).

This guide covers what the vendor documents, how to point clients at WinGate, and how to send its outgoing traffic to an upstream proxy such as a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=wingate-windows-proxy-server-setup) static residential endpoint (HTTP and SOCKS5 plans). I did not install WinGate for this article. Everything below follows the vendor's website and help pages, read on 2026-12-21, and menu labels may differ in your version.

## What WinGate provides

From the vendor pages:

- A caching HTTP proxy, intercepting, forward and reverse proxy modes, HTTPS inspection and a SOCKS server. The home page lists version 9.6 among its recent news and offers a 30 day trial.
- A WWW Proxy service installed by default, with FTP, POP3 and RTSP proxies as optional services.
- NAT, routing and a firewall, supplied by a network-layer driver.
- User management with a built-in user database, Windows accounts or Active Directory, with NTLM supported, plus web access control and a policy system.

## Point clients at WinGate

There are three documented connection methods: application proxy, NAT, and the WinGate Internet Client. The simplest is the application proxy.

1. On the WinGate server, confirm the WWW Proxy service is running and note its service port in the service properties.
2. In the browser or app on the client, set the proxy to the **LAN IP of the WinGate server** and that port.
3. For SOCKS clients, install the SOCKS service. The help states it listens on port 1080 by default and automatically binds adapters WinGate marks as Internal. Clients must use the server's LAN IP and the same port.

Test from a client:

```bash
curl -x http://192.0.2.10:PORT https://api.ipify.org
curl --socks5-hostname 192.0.2.10:1080 https://api.ipify.org
```

Replace `192.0.2.10` and `PORT` with your server and service port. Both should return the server's outward address.

## Chain to an upstream proxy

WinGate network services have a **Connection** tab that sets how the service reaches remote servers via an upstream proxy. By default services connect directly. You enter the upstream proxy address, then choose the type. The vendor lists three:

| Type | Meaning |
|---|---|
| Normal proxy | Connects to the requested server via an upstream proxy, as with an ISP or cascaded cache. |
| SOCKS4 server | Connects through a SOCKS4 server. |
| HTTP proxy using CONNECT | Tunnels through the HTTP proxy, and the help says you may need to provide credentials. |

What this means for an authenticated endpoint:

- The documented option that mentions credentials is **HTTP proxy using CONNECT**. Use your provider's HTTP host and port (`proxy.example.com:8080`) and the username and password it gave you.
- **SOCKS5 as an upstream type is not listed** in the pages I read, so I cannot confirm chaining to a SOCKS5 endpoint. Use the HTTP port unless the help for your version says otherwise.
- The pages do not say whether the Normal proxy type sends credentials. Test it against your endpoint instead of assuming it does.
- The help also describes a Connection control item in the Policy system, which can choose the connection method per request.

After saving, request the IP-check URL from a client. The address should now be the upstream endpoint's, not your office connection's. If it is not, the service you configured is not the one the client uses.

## Keep it from becoming an open proxy

A gateway that accepts anyone is a liability. Before you leave it running:

1. On each service's **Bindings** tab, listen only on the internal LAN interface, never the internet-facing one.
2. Require users to authenticate, and create accounts for each person.
3. Block the service ports at your border firewall from outside the LAN.
4. Use web access control rules for sites the network should not reach, and review the logs.
5. Keep upstream credentials only in WinGate's configuration, not on client machines.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Clients get connection refused | Wrong LAN IP or service port, or the service is not bound to that adapter | Check the service's port and **Bindings** tab |
| HTTP clients work but SOCKS clients fail | The SOCKS service is not installed | Install it and use port 1080 unless you changed it |
| Exit IP is still the office address | The **Connection** tab was changed on a different service | Set the upstream on the service your clients use |
| Upstream proxy rejects requests | Connection type or credentials do not suit the endpoint | Use **HTTP proxy using CONNECT** with the HTTP port and recheck credentials |
| Strangers can use the proxy | A service is bound to the internet-facing adapter | Bind to internal interfaces only, require authentication and block the port at the firewall |

## Undo

Set the Connection tab back to direct, stop or remove the services you added, and point clients back to their old proxy settings. See [ProxyJam pricing](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=wingate-windows-proxy-server-setup) for endpoint plans.
