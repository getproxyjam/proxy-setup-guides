---
title: "Selenium Proxy Setup with Authentication"
description: "Configure a proxy in Selenium WebDriver for Chrome and Firefox, handle proxy authentication, and verify the browser exit address."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/selenium-proxy-authentication"
primary_keyword: "selenium proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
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

Do not embed credentials in `--proxy-server=http://user:pass@host:8080` and expect them to work. Chrome ignores the user information there and will show an authentication prompt or fail with `ERR_PROXY_AUTH_REQUESTED`. There are two practical ways to authenticate:

1. **A browser extension that answers the proxy auth challenge.** Load an unpacked extension with `options.add_extension(path_to_zip)` that supplies credentials for the proxy host. This works in headed and headless runs, but extension packaging and Manifest V3 background behavior need to be tested against your Chrome version.
2. **A WebDriver library that handles proxy authentication for you.** `selenium-wire` exposes `seleniumwire_options={"proxy": {"http": "...", "https": "..."}}` and injects an auth handler. It is a separate project, so pin versions and confirm compatibility with your Selenium release.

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

The sequence for debugging is short: print the exit IP, check the proxy host and port, then inspect the failure status. A proxy authentication failure in Chrome surfaces as `ERR_PROXY_AUTH_REQUESTED` or `ERR_TUNNEL_CONNECTION_FAILED` in some setups. A certificate error from the target can be caused by TLS interception on the proxy path; fix the CA trust rather than disabling certificate checks permanently. If the page loads but the content looks regional, verify the endpoint region and check whether DNS is resolved locally or remotely.

Respect the target site's terms and rate limits. A proxy gives an automation job a predictable network path, not permission to exceed access rules or hide abusive behavior.
