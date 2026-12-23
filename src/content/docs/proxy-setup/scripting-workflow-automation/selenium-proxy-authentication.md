---
title: "Selenium Proxy Setup with Authentication"
description: "Configure a proxy in Selenium WebDriver for Chrome and Firefox, handle proxy authentication, and verify the browser exit address."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/selenium-proxy-authentication"
primary_keyword: "selenium proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://www.selenium.dev/documentation/webdriver/drivers/options/"
  - "https://www.selenium.dev/documentation/webdriver/browsers/chrome/"
  - "https://www.selenium.dev/documentation/webdriver/browsers/firefox/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=selenium-proxy-authentication"
related:
  - "playwright-browser-proxy-setup"
  - "puppeteer-proxy-configuration"
  - "embedding-proxy-in-application-code"
---

Selenium drives a real browser through WebDriver, and the browser makes the network requests. That means proxy settings belong to the browser launch options, not to the Python process. The Python script itself can run behind a different proxy or none at all. Getting the browser to use an authenticated HTTP or SOCKS5 endpoint requires the right launch arguments and, for Chrome, a plan for credentials, because Chrome does not accept a username and password inside the proxy server argument.

Tested on 2026-12-23: Selenium 4.55.0 (Python 3.13) with Chromium 156.0.8078.159 and Firefox ESR 153.9.0 with geckodriver 0.36.0 (node:26.15.1-trixie-slim), against a local authenticated test proxy. The Chrome and Firefox examples loaded pages only through a proxy port that needs no login; the authenticated port produced only the failures listed below.

## Browser and driver prerequisites

Install Selenium with your package manager, have Chrome, Firefox, or Edge installed, and let Selenium Manager resolve the matching driver in current Selenium 4 releases. A minimal script looks like this:

```python
from selenium import webdriver
from selenium.webdriver.chrome.options import Options

options = Options()
options.add_argument("--proxy-server=http://proxy.example.com:8080")

driver = webdriver.Chrome(options=options)
try:
    driver.get("https://api.ipify.org")
    print(driver.find_element("tag name", "body").text)
finally:
    driver.quit()
```

Run the script and compare the printed address with your direct address and with the endpoint address in your provider dashboard. If ProxyJam is the provider, use the host, port, and credentials from the [ProxyJam static residential proxy](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=selenium-proxy-authentication) settings. A matching direct address means the argument was not applied, a different browser profile already has a proxy extension, or a system policy overrides it.

## Chrome: HTTP versus SOCKS5

Chrome accepts a proxy server through `--proxy-server`. The scheme determines the protocol:

```
--proxy-server=http://proxy.example.com:8080
--proxy-server=socks5://proxy.example.com:1080
```

A host and port without a scheme is treated as an HTTP proxy. For SOCKS5, some Chrome builds require resolving DNS locally; if you must resolve names on the proxy side, test with an IP echo endpoint and check that the target hostname resolves as expected. Chrome also supports a bypass list:

```python
options.add_argument("--proxy-bypass-list=localhost;127.0.0.1;*.internal.example")
```

Chrome separates bypass entries with semicolons. Keep loopback and internal domains in the list so driver health checks and local apps do not leave through the proxy. Also consider adding `--proxy-bypass-list` alongside `--proxy-server` when testing locally served pages.

Do not embed credentials in `--proxy-server=http://user:pass@host:8080`: in the test Chromium showed an error page saying the site cannot be reached. There are two practical ways to authenticate:

1. **A browser extension that answers the proxy auth challenge.** Load an unpacked extension with `options.add_extension(path_to_zip)` that supplies credentials for the proxy host. This works in headed and headless runs, but extension packaging and Manifest V3 background behavior need to be tested against your Chrome version.
2. **A WebDriver library that handles proxy authentication for you.** `selenium-wire` exposes `seleniumwire_options={"proxy": {"http": "...", "https": "..."}}` and injects an auth handler. It is a separate project, so pin versions and confirm compatibility with your Selenium release: in a fresh Python 3.13 environment its import failed with `ModuleNotFoundError: No module named 'pkg_resources'`.

Alternatively, some providers offer endpoint authentication by allowlisting your public IP. That avoids browser auth prompts but is usually unsuitable for rotating residential pools and ties the endpoint to the machine's address. Use the mode supported by your provider.

## Firefox: preferences

Firefox configures its proxy through preferences. Set the proxy type and host and port in the options profile:

```python
from selenium import webdriver
from selenium.webdriver.firefox.options import Options

options = Options()
options.set_preference("network.proxy.type", 1)
options.set_preference("network.proxy.http", "proxy.example.com")
options.set_preference("network.proxy.http_port", 8080)
options.set_preference("network.proxy.ssl", "proxy.example.com")
options.set_preference("network.proxy.ssl_port", 8080)
options.set_preference("network.proxy.no_proxies_on", "localhost, 127.0.0.1, .internal.example")

driver = webdriver.Firefox(options=options)
```

For SOCKS5, set `network.proxy.socks` and `network.proxy.socks_port` and set `network.proxy.socks_remote_dns` to `True` if you want Firefox to send hostnames to the proxy for resolution. Firefox may also prompt for proxy credentials in headed mode. For unattended runs, test whether the target flow triggers an auth prompt and use an extension or allowlisted endpoint if it does.

## Reducing leaks and flakiness

WebRTC can reveal local or public addresses even when HTTP traffic uses a proxy. For automation that needs the proxy address to be the only egress, disable or restrict WebRTC through browser policy or a preference where appropriate, and accept that some sites need WebRTC for legitimate features. Also clear or use a fresh profile per run. Reusing a logged-in profile with cookies from a previous address can cause session checks to fail.

Always set explicit page load timeouts and close the driver in a `finally` block. A hung proxy connection otherwise leaves a browser process running. For long jobs, recreate the driver periodically if memory grows.

## Verify and debug

The sequence for debugging is short: print the exit IP, check the proxy host and port, then inspect the failure status. A missing proxy login in headless Chromium can produce no exception at all, only an empty page. A certificate error from the target can be caused by TLS interception on the proxy path; fix the CA trust rather than disabling certificate checks permanently. If the page loads but the content looks regional, verify the endpoint region and check whether DNS is resolved locally or remotely.

Respect the target site's terms and rate limits. A proxy gives an automation job a predictable network path, not permission to exceed access rules or hide abusive behavior.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| Chrome: the script exits normally but prints an empty line | The proxy wants a login and `--proxy-server` cannot send one. | Use IP allowlisting or one of the two methods above. |
| Chrome: the body is an error page saying the site can't be reached | Credentials were written into `--proxy-server`. | Remove them from the argument. |
| `selenium.common.exceptions.WebDriverException: Message: unknown error: net::ERR_PROXY_CONNECTION_FAILED` | Wrong proxy host or port. | Check the argument. |
| Firefox: the page never loads and Selenium raises a `TimeoutException` | The proxy wants a login that headless Firefox cannot answer. | Use an allowlisted endpoint or an extension. |
