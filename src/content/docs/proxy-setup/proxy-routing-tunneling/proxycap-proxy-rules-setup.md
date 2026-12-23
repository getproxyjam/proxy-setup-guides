---
title: "ProxyCap Setup: Routing Rules and Chains"
description: "Configure ProxyCap servers and rules for selected apps or destinations. Set up HTTP or SOCKS5 routing, understand chaining, and review the move to NetDetour."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/proxycap-proxy-rules-setup"
primary_keyword: "proxycap"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.proxycap.com/"
  - "https://netdetour.com/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxycap-proxy-rules-setup"
related:
  - "proxifier-proxy-rules-dns-setup"
  - "win2socks-transparent-proxy-windows"
  - "sockscap64-legacy-app-proxy-setup"
---

In ProxyCap, add your SOCKS5 or HTTP endpoint to the Proxy Servers list, then create a rule that selects an application or destination and uses that server as its action. Rules are read top to bottom, so place direct exceptions first. New installs should look at NetDetour, which replaces ProxyCap.

ProxyCap is a Windows and macOS application that redirects traffic from programs that do not support proxy settings. You define proxy servers, then create rules that decide which traffic uses which proxy, goes direct, or is blocked. It supports SOCKS4, SOCKS5, HTTP, HTTPS, and SSH tunnels, plus proxy chains and DNS options.

One status note before the steps: the ProxyCap website now says ProxyCap has been superseded by **NetDetour** and redirects to `netdetour.com`. The concepts and dialog structure remain similar, but menu names and supported features can differ between the final ProxyCap builds and the current NetDetour releases. Use this guide to understand the model and, for a new install, follow the NetDetour documentation; for an existing ProxyCap installation, the steps below describe the usual interface.

## How ProxyCap routes traffic

ProxyCap works with a network interception layer and a rule table. Every connection is compared against the rules from top to bottom, and the first rule that matches decides the action. A rule can match on application path or name, destination host or IP range, and protocol or port. The action can point to a named proxy server, a proxy chain, a direct connection, or a block action.

That ordering makes rule design the most important part of setup. A broad rule that sends all traffic through a proxy at the top of the list will catch everything below it. Put specific direct exceptions for local networks and internal services above a general proxy rule, then add the catch-all rule last.

## Adding a proxy server

Open the Proxy Servers list and add a new entry. You will need:

| Field | Notes |
|---|---|
| Type | SOCKS5, SOCKS4, HTTPS, HTTP, or SSH, matching the endpoint |
| Server / hostname | Proxy hostname or IP address |
| Port | Assigned proxy port |
| Username / password | Endpoint credentials if the server requires authentication |
| Key file | Only for SSH proxy types that use key authentication |

For a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxycap-proxy-rules-setup), choose SOCKS5 for the SOCKS5 port, or the HTTP-based type that your build's documentation gives for a `CONNECT` proxy for the HTTP port, then enter the host, port, username, and password. Give the entry a clear name such as `ISP-SOCKS5` so rules are readable later.

Use the built-in test function on the proxy entry to check reachability. If the test fails, confirm that the protocol type matches the port, that the endpoint is not restricted by IP allowlisting, and that no local firewall blocks outbound access to the proxy port. If the test succeeds, the client can complete a handshake with the proxy; testing a real destination through a rule is still required.

## Creating proxy rules

Open the Rules list and add a new rule. A typical rule for one application looks like this:

- **Applications:** the full path to the executable you want redirected.
- **Destinations:** leave as any destination while testing, or specify a domain or IP range.
- **Protocols/ports:** any, or the specific ports the app uses.
- **Action:** the named proxy server you created.

Save and apply the rules. Launch the application and confirm from ProxyCap's connection monitor or log that its connections list the proxy server and the rule that matched. If connections show as direct, the application path may be different from the process that opens the socket, for example a launcher spawning a browser child process. Add the child process or use a name-based match.

When you want only certain websites to use the proxy, create rules keyed by destination host or IP with the proxy action and leave other traffic direct. For local network access, create direct rules for private IPv4 and IPv6 ranges and for local hostnames above any broad proxy rule. The exact list of private ranges is the same as in most routing tools: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `127.0.0.1/8`, and the IPv6 unique local and loopback ranges.

## Proxy chains and DNS

Chains let traffic pass through multiple proxies in sequence. Add the proxies in the order the connection should traverse them. Every hop must reach the next one, and an authentication failure at any hop breaks the connection. Chains add latency and failure points, so use them only when a requirement makes them necessary.

DNS behavior depends on the proxy type and rule settings. With SOCKS5 and HTTPS proxies, proxy-side resolution can send the destination hostname to the proxy instead of resolving it locally. That is usually desirable when you want the destination to see the proxy's region. Verify with a DNS leak page, because a direct DNS rule or an application with its own resolver can still send names to the local network.

## Verification and troubleshooting

With rules applied:

1. Start the application and watch ProxyCap's connection view. Confirm the matched rule and proxy name.
2. From a browser or `curl.exe`, query an IP echo endpoint such as `https://api.ipify.org`. Compare the answer with your direct address and with the endpoint IP shown in the ProxyJam dashboard.
3. Turn ProxyCap off and repeat the check to confirm that the rule is what changed the route.
4. Test a local network resource to make sure direct rules for private ranges still work.
5. For a chained setup, test each hop separately before testing the chain.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Connections show as direct | No rule matched, often because a launcher's child process opens the socket | Add the child executable or match by name |
| A specific rule never applies | A broader rule sits above it in the list | Move direct exceptions and narrow rules to the top |
| Server test fails | Proxy type does not match the port, or an outbound firewall blocks it | Pair SOCKS5 with the SOCKS5 port; for the HTTP port, try the other HTTP-based type |
| A chain fails although single servers work | One hop cannot reach or authenticate to the next | Test each server, then add hops one at a time |
| Menus do not match an older tutorial | The build in front of you is NetDetour, not ProxyCap | Follow the NetDetour documentation |

## Current status and alternatives

Because ProxyCap's site points to NetDetour, treat this article as guidance for existing licenses and for learning the rule model. NetDetour lists proxy chains, name resolution options, SSH tunnels, connection monitoring, in-app testing, UDP blocking rules, and single sign-on. Review its release notes before migrating.

When choosing a new client, compare rule granularity, DNS-through-proxy support, UDP handling, logging, and licensing. For a stable single endpoint, a static ISP proxy from ProxyJam pairs well with simple per-app rules. Review [ProxyJam plans](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxycap-proxy-rules-setup) when planning multiple endpoints, and use proxy routing only in line with the terms of the services you access.
