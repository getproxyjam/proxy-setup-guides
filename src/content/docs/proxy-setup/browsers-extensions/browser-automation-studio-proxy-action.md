---
title: "Browser Automation Studio Proxy Setup"
description: "Configure the Proxy action in Browser Automation Studio, route HTTP or SOCKS5 traffic, and load lists for multithreaded tasks."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/browser-automation-studio-proxy-action"
primary_keyword: "browser automation studio proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://wiki.bablosoft.com/doku.php?id=how_to_set_proxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=browser-automation-studio-proxy-action"
related:
  - "zennoposter-proxy-action-setup"
  - "brave-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
---

In Browser Automation Studio, add the **Proxy** action at the start of the script, set the type to HTTP or SOCKS5 and enter the endpoint, then switch the action to **Execute And Add** so it also runs while you test in the editor.

Browser Automation Studio, usually shortened to BAS, is a Windows tool from Bablosoft for building scripts that drive a browser or send HTTP requests. It is commonly used for workflows that run in many threads, each with its own account, session, or region. BAS has a single dedicated action for browser proxies, called simply Proxy, plus resources for feeding different addresses to different threads.

This guide covers where the Proxy action lives, which formats it accepts, the development-mode setting that confuses almost everyone at first, and the resource setup for multithreaded work.

## Where the Proxy action goes

In the script editor, search for Proxy and add the Proxy action from the Browser group. Unlike some automation tools that bury proxy settings in a global preferences panel, BAS applies the proxy per thread when the action runs. Place it at the very top of the script, before any page load or other browser action. Everything executed after the action uses the proxy; anything before it can go direct.

The action lets you enter a proxy string, select a proxy type (HTTP or SOCKS5), and optionally fill separate login and password fields. If your credentials are already inside the proxy string, leave the separate login and password fields empty. Once the action has run, every network request of that thread travels through the chosen endpoint. To switch mid-run, run the action again with a new value. An empty value or the Reset action removes the proxy.

A detail worth knowing: BAS sends DNS queries through the proxy, so hostname lookups follow the tunnel rather than your local resolver. That is helpful when the region assigned to the endpoint should also determine how domains resolve. Flash is disabled by default in BAS; historically Flash could bypass the proxy, so leave it disabled unless you have a specific reason to enable it.

## Accepted proxy string formats

BAS parses several common layouts, for example:

```
host:port
username:password@host:port
socks5://host:port
http://host:port
```

It also accepts delimited variants with the credential fields in different positions, but the safest approach is to use an explicit scheme and at sign format:

```
http://USERNAME:PASSWORD@HOST:PORT
socks5://USERNAME:PASSWORD@HOST:PORT
http://IP:PORT
```

The last line is the IP-allowlist form for a provider that recognizes your machine's public address without a login. For an endpoint from a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=browser-automation-studio-proxy-action), copy the host, port, and credentials from the dashboard and match the protocol to the correct port. A SOCKS5 port used with HTTP, or the opposite, is a common cause of failed threads. If you paste credentials into the string, do not also fill the separate login and password fields, because duplicated values can confuse authentication.

## The "Only Add" mode trap

By default, the Proxy action is added in "Only Add" mode. In that mode the action runs in compiled or production execution but is skipped while you test the script in the editor. The result is predictable but frustrating: you run the project in development, visit an IP checker, and see your real address. The proxy is not broken; the action was not executed.

For development and testing, switch the action to "Execute And Add" mode so it runs both in the editor and in production. Keep this in mind when reading logs or reproducing bugs: an editor run with Only Add mode never tested the proxy path.

## Give each thread its own proxy from a resource

Hardcoding one proxy string is fine for a single-thread task, but multithreaded scripts need a pool. The documented approach is to create a resource of type file or URL so the person running the script can supply the list at launch.

Create a resource, name it something clear such as PROXY, and choose the file type with line-by-line reading. Point it at a text file with one proxy per line. In the Proxy action, click the proxy string field and choose the option to load from file, user input, or database, then select the PROXY resource. Each thread takes the next line.

If a proxy fails, the thread can restart with a new proxy from the list. This interacts with the fail counter: review the allowed fail number so threads do not retry forever on dead endpoints, and wrap error-prone actions in functions so one failure does not always stop the whole thread.

A resource can also hold multi-use settings, such as how many times each line may be used before moving on. Review those defaults when your endpoints allow many connections, or when you need a fresh address every run.

## Security and geolocation options

The Proxy action includes security-related settings, such as changing geolocation to match the proxy. Enabling geolocation alignment can reduce obvious mismatches between the IP and the browser's reported location, but it does not guarantee consistency across time zone, language, or other fingerprint details. Test what the target actually checks rather than relying on a single toggle.

Proxies only affect the network path. Cookies, local storage, fonts, and other browser characteristics persist inside the profile you use, so manage profiles as deliberately as the proxy assignment.

## Verify the route

Add a page load of `https://api.ipify.org` or `https://ipinfo.io/json` right after the Proxy action. In Execute And Add mode, the page should show the proxy address from your list, not your own. Run two threads with two different lines and confirm the two differ. Remove the IP check from the production script, or place it behind a debug branch.

If you need to test outside BAS, run the same string through curl:

```bash
curl -x "http://USERNAME:PASSWORD@HOST:PORT" https://api.ipify.org
```

If that fails, the endpoint, port, scheme, or credentials are the issue rather than BAS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Your real IP appears while testing in the editor | The action is in **Only Add** mode | Change it to **Execute And Add** |
| First page loads direct | The Proxy action sits below a page load | Move it to the top of the script |
| Authentication fails | Credentials are in the string and in the login fields, or in the wrong order | Use one form only: `http://user:pass@host:port` |
| SOCKS5 line fails | Type or scheme is set to HTTP, or the port is the HTTP port | Match type, scheme and port |
| Threads fail immediately | Dead lines in the resource file, or your IP is not allowlisted | Test a line with curl and clean the list |

## Automation boundaries

Running multiple threads through a proxy pool increases request volume against target sites. Size concurrency to what a site permits, respect its terms and rate limits, and use proxies for legitimate testing and account separation. A proxy changes a request's origin address; it does not grant permission to automate a service or bypass access controls.
