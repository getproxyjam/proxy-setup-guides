---
title: "Human Emulator Proxy Setup"
description: "Configure a proxy in Human Emulator through the settings dialog or the browser enable_proxy function, verify the exit IP, and handle authentication."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/human-emulator-proxy-setup"
primary_keyword: "human emulator"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://humanemulator.net/wiki/doku.php?id=en%3Ageneral-settings"
  - "https://humanemulator.net/wiki/doku.php?id=en%3Aobjects%3Abrowser%3Aproxy%3Aenable_proxy"
  - "https://humanemulator.net/wiki/doku.php?id=en%3Aobjects%3Abrowser"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=human-emulator-proxy-setup"
related:
  - "selenium-proxy-authentication"
  - "puppeteer-proxy-configuration"
  - "embedding-proxy-in-application-code"
---

Human Emulator is a Windows desktop automation tool that drives its own built-in browser from scripts. Proxy configuration therefore has two sides: a global setting in the program's settings dialog, and script-level commands that switch the proxy on for the current copy of the emulator. The script-level method is the one most automation needs, because each running copy of the program can hold its own proxy, which lets parallel jobs use different addresses.

## Prerequisites

Install Human Emulator on Windows and confirm you can run a basic script that opens a page. You need the proxy endpoint details: host, port, protocol (HTTP or SOCKS5), and credentials if the endpoint uses authentication. A static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=human-emulator-proxy-setup) suits repeated tasks that need a stable address across a session. Verify the endpoint with a normal browser or command line tool first.

The proxy function names below follow the Human Emulator 7.x reference. Older builds differ in credential syntax, so check the version in Help or About before relying on a particular argument format.

## Method 1: The settings dialog

Open the settings dialog from the menu `Tools > Settings`, or press `F9`. On the `Browser` tab you can set the built-in browser model, user agent, screen resolution, and start page. The current proxy field accepts a proxy value for the session and is not saved after exit by default. For longer-lived configuration, save the settings to an INI file and load it on another run.

The settings dialog also includes an option to reset proxy settings at the end of a script. Enabled by default, it returns the program to its prior settings when a script stops. If you disable it, a proxy may persist after the script stops and confuse the next run.

Other browser-level options affect what a site can observe. The Browser tab notes that changing proxy settings does not prevent WebRTC from revealing an address if WebRTC is enabled. Review WebRTC and user agent settings together with the proxy, and restart the program when a setting requires it.

## Method 2: The enable_proxy script function

Scripts call methods on the browser object. The core function is:

```
enable_proxy($connection, $proxy, $recreate = true)
```

The parameters work as follows:

- `$connection` is kept for compatibility with older versions. Current documentation suggests passing an empty string, while older examples show `"all connections"`. Both forms appear in the official samples.
- `$proxy` is the endpoint string. Without authentication it is `host:port`. Since version 7.0.7 you can append credentials with semicolons: `host:port;login;password`. For SOCKS, prefix the address with `socks://` or `socks5://` according to the reference example.
- `$recreate`, available since version 6.0.44, controls whether the browser is recreated immediately. The default `true` applies the change right away. Set it to `false` only if your script recreates the browser itself later.

The function returns `true` on success and `false` on failure. Always check the return value. A simple PHP script looks like this:

```php
<?php
// Connect to the running copy using the header the program generates.
$endpoint = "proxy.example.com:8080;myuser;mypassword";

$applied = $browser->enable_proxy("", $endpoint);
if (!$applied) {
    echo "Proxy was not applied, stopping.\n";
    $app->quit();
}

echo "Active proxy: " . $browser->get_current_proxy() . "\n";
$browser->navigate("https://api.ipify.org");
```

Set the proxy before the first navigation. Pages loaded before the call use the previous route, so a later call cannot retroactively change them.

Two companion functions complete the lifecycle. `get_current_proxy` reports the active proxy string, which is useful in logs when debugging multiple copies. `disable_proxy` cancels proxy usage for a connection and returns the browser to a direct connection. Call it at the end of a script if later scripts in the same program copy must run without the proxy.

## Working with multiple copies

Because the proxy applies to the current copy of the browser, you can run several copies in parallel and give each one a different endpoint. Assign slots deterministically, for example by reading a list of endpoints from a file and indexing it by a copy number passed through an environment variable or command line argument. That way a restarted copy picks the same endpoint and keeps session consistency for sites that remember the address.

Log the slot and the endpoint host without the password, and stop a copy when `enable_proxy` returns `false` instead of letting it run on a direct connection. If two copies show the same exit IP in your verification step, check the indexing logic before suspecting the provider.

## Verification and common failures

Verification uses an address echo service. The reference example uses the connection object's `get_real_ip` function to ask an external service for the address seen by the internet, and navigates to a site that displays the client IP. Compare that address with your own address and with the endpoint recorded for your ProxyJam order. If they match, the proxy was not applied: check that the call happened before navigation, that `$recreate` was not set to `false`, and that the endpoint string has no extra spaces.

If `enable_proxy` returns `false`, the string is malformed or the format is not supported by your version. Use `host:port;login;password` with no scheme for HTTP, and check whether your build predates 7.0.7 if credentials are ignored. If the browser still asks for credentials, the build may be older than 7.0.7 or the endpoint may be configured for IP allowlisting rather than username and password. If every copy times out, confirm the port belongs to the protocol you specified, because an HTTP port used as SOCKS will fail.

## Profiles and responsible use

Human Emulator also supports browser profiles that bundle proxy, user agent, cookies, and other settings as JSON files loaded per tab or copy. Configure the proxy inside the profile or apply it with the script function, and keep credentials out of shared files.

Use automation tools that imitate input for legitimate testing and repetitive tasks. A proxy changes the outbound route; it does not change the target site's terms or your legal obligations. Keep request rates reasonable and avoid bulk account creation, spam, or access to data you are not permitted to collect.
