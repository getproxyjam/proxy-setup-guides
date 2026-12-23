---
title: "ZennoPoster Proxy Setup: Set Proxy Action"
description: "Configure ZennoPoster proxies with the Set proxy action, valid string formats, and per-thread lists. Test the route and troubleshoot failures."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/zennoposter-proxy-action-setup"
primary_keyword: "zennoposter proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://zennolab.atlassian.net/wiki/spaces/EN/pages/924451321/Browser+settings"
  - "https://zennolab.atlassian.net/wiki/spaces/EN/pages/924582173/Using+a+proxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=zennoposter-proxy-action-setup"
related:
  - "browser-automation-studio-proxy-action"
  - "yandex-browser-proxy-configuration"
  - "vivaldi-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
---

In ZennoPoster, add **Browser > Settings > Set proxy** before the first page load and pass the endpoint as `protocol://login:password@host:port`. HTTP request actions have their own proxy field, so set that too.

ZennoPoster is a Windows automation tool for building browser and HTTP workflows. You design templates visually in ProjectMaker and run them in ZennoPoster, often across several threads. Proxies are a core part of many templates, and the program has two related mechanisms: the Set proxy action for choosing the active proxy during a run, and the ProxyChecker subsystem for storing, checking, and handing out lists of proxies.

This guide focuses on the practical path: getting one working proxy into a template, formatting it correctly, and giving each thread its own endpoint without leaking traffic from your real address.

## Set a proxy with the Browser settings action

In ProjectMaker, open your project and add the action Browser, then Settings. In the action's property list, choose Set proxy. Place it at the top of the project, connected before the first page load or any other browser navigation. A proxy set after a page has started loading applies only to later requests, so ordering matters.

The Set proxy action accepts a proxy string or a project variable. The documented format is:

```
protocol://login:password@host:port
```

with authentication, or:

```
protocol://host:port
```

without authentication. The protocol can be `http`, `socks4`, or `socks5`. If you omit the protocol, ZennoPoster assumes HTTP. That default is convenient for plain HTTP proxies, but it causes silent failure on a SOCKS5 port. Always write the scheme explicitly for SOCKS5.

The action also has a variant that lets you fill in type, address, port, login, and password in separate fields if you prefer not to build a string. That can be easier for a single fixed proxy, while a formatted string from a provider is easier to pass through a variable.

If you use a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=zennoposter-proxy-action-setup), copy the host, port, username, and password into the string. For example:

```
http://user:pass@proxy.example.com:8080
socks5://user:pass@proxy.example.com:1080
```

Do not paste the colon-separated `host:port:user:pass` format unless the specific input supports it; ZennoPoster's documented layout places credentials before the host separated by an at sign.

## Emulation and exit IP options

Set proxy includes checkboxes for emulating geolocation, time zone, and WebRTC to match the proxy's exit address. These help the browser present a coherent location profile when the endpoint is in another region. Whether to enable them depends on the target site and your task. If the proxy provider's endpoint geolocation differs from the exit address, review the result rather than assuming accuracy.

The action can detect the proxy exit IP automatically through ZennoLab servers or you can specify it manually. There is also an ignore-errors option that controls what happens if detection fails. Read that option carefully: ignoring errors may let the step continue with partial data, while disabling it makes a failed proxy check stop the step. For debugging, turning ignore-errors off usually exposes problems sooner.

## Supply different proxies to different threads

A template with multiple threads should not hardcode one proxy string if each thread is supposed to use a different address. The common pattern is a proxy list:

1. Prepare a text file with one proxy per line in the documented string format.
2. In ProjectMaker, add a List action and point it at the file. Turn on loading from the file.
3. Add a List processing action to take one line per run. Choose an option that removes the line after it is taken, and store the result in a variable such as `{-Variable.proxy-}`.
4. In Set proxy, pass `{-Variable.proxy-}` instead of a literal address.
5. Enable saving list changes to the file if multiple threads share one list. Without that sharing, each thread may work on its own copy and pick the same first line.
6. In ZennoPoster's project settings, configure threads and make sure the project-level proxy assignment does not conflict with the action's own setting.

ZennoPoster ships with a ProxyChecker that can load sources, test proxies against rules, and allocate them to templates. The Get proxy action, in the Proxychecker group, returns a proxy from the checker or the current active project proxy into a variable. A proxy returned by Get proxy still needs to be installed for the browser with Set proxy, unless the project-level proxy setting applies it.

## HTTP request actions use their own proxy field

Set proxy changes the built-in browser. Actions such as GET request and POST request have their own proxy option and can run without loading a page. If your template mixes browser steps and direct HTTP requests, set those request actions to use the active project proxy or pass the same variable into their proxy field. Otherwise the browser traffic goes through the proxy while direct requests leave from your real IP, which is easy to miss when only checking one page.

## Verify the exit before a full run

After Set proxy, add a Go to page action or navigate manually in the ProjectMaker browser to `https://ipinfo.io/json` or `https://api.ipify.org`. The address returned should match the proxy endpoint, not your own connection. The browser status bar in ZennoPoster and ProjectMaker also shows the active proxy, or reports no proxy when none is set.

When something fails, test the proxy outside ZennoPoster first:

```bash
curl -x "http://user:pass@host:8080" https://ipinfo.io/json
```

If curl fails, the host, port, scheme, or credentials are wrong, or the endpoint is offline. If curl succeeds but ZennoPoster does not, check the string format, confirm Set proxy runs before navigation, and inspect logs for a failed exit IP detection step.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| A `host:port:user:pass` line does not work | That layout is not the documented format | Use `protocol://user:pass@host:port` |
| SOCKS5 endpoint fails | The scheme is missing, so HTTP is assumed | Start the string with `socks5://` |
| Browser steps use the proxy but GET or POST requests show your IP | Request actions have their own proxy field | Pass the same variable or the project proxy to each request action |
| All threads take the same line | List changes are not shared between threads | Enable saving list changes to the file |

## Keep automation reasonable

Multiple threads and rotating endpoints multiply the request rate a target receives. Respect site terms, rate limits, and local law, and size your thread count to what the target allows. A proxy changes where requests come from; it does not authorize automated access that a site forbids.
