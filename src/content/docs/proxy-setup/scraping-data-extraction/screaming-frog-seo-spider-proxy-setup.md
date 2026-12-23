---
title: "Screaming Frog Proxy Setup"
description: "Configure an HTTP proxy in Screaming Frog SEO Spider, verify the exit address, and fix timeouts, authentication errors, and blocked crawls."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/screaming-frog-seo-spider-proxy-setup"
primary_keyword: "screaming frog proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.screamingfrog.co.uk/seo-spider/user-guide/configuration/"
  - "https://www.screamingfrog.co.uk/seo-spider/tutorials/http-status-codes-when-crawling/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=screaming-frog-seo-spider-proxy-setup"
related:
  - "curl-proxy-configuration"
  - "scrapebox-proxy-manager-setup"
  - "a-parser-proxy-checker-task-setup"
---

In Screaming Frog SEO Spider, open the proxy panel, enable **Use Proxy Server**, enter the host and port of an HTTP proxy, add credentials if required, and restart the crawl. Test the same endpoint with curl first.

Screaming Frog SEO Spider crawls websites from the machine where it runs. That is fine for a small site owned by your team, but becomes a problem when the target applies geo-restrictions, blocks your office IP, or you need to see pages as a search engine would from another country.

The SEO Spider can send crawl traffic through an HTTP proxy. This guide covers where to configure it, how to validate the connection, and what to check before blaming the proxy for a failed crawl.

## Where to find proxy settings

Open the configuration dialog from the menu. In current builds the path is **Configuration > System > Proxy**; older versions expose the same panel under **File > Settings > Proxy** (or **Screaming Frog > Settings > Proxy** on macOS). The panel is a single form:

| Setting | Purpose |
|---|---|
| Use Proxy Server | Master switch that enables proxy routing |
| Proxy Server / Address | Hostname or IP address of the proxy |
| Port | TCP port for the proxy listener |
| Use Proxy Credentials | Enables username and password fields |
| Username / Password | Authentication data sent to the proxy |

Enter host and port exactly as they appear in the provider dashboard. For a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=screaming-frog-seo-spider-proxy-setup), use the endpoint hostname, port, and account credentials. Click **OK**, then start or restart a crawl for the setting to take effect.

The SEO Spider expects an HTTP proxy. If your provider gives you separate HTTP and SOCKS ports, use the HTTP one. A SOCKS-only endpoint is not useful here unless you place a local converter in front of it.

## Check the connection before a large crawl

A single manual check saves guesswork. Open any URL in the SEO Spider's internal browser or run a tiny crawl of one page while the proxy is enabled. Then verify the exit IP with curl using the same endpoint:

```bash
curl -x http://user:pass@proxy-host:port --max-time 20 https://api.ipify.org
```

Compare the returned address with the IP shown in your provider dashboard. If they match, the endpoint works. A crawl failure after that is likely a target response, a timeout, or an authentication field issue inside the SEO Spider.

## Authentication failures

The SEO Spider sends credentials using HTTP basic authentication. If every request returns HTTP 407, check for these issues:

- **Use Proxy Credentials** is not ticked even though you filled the fields.
- The password has leading or trailing whitespace copied from a spreadsheet or PDF.
- You pasted the full `host:port:user:pass` line into one field instead of splitting it.
- The endpoint is IP-authorized only and does not accept credentials; leave the fields empty after allowlisting your public IP.
- The subscription or endpoint has expired in the provider dashboard.

## Tune crawl speed and timeouts

Residential and ISP proxies add latency compared with a direct connection, so a crawl configuration sized for a local cable connection can time out through a distant proxy.

Under **Configuration > Speed**, lower the maximum threads and URLs per second for the first run. Start with two or three concurrent threads and a modest rate, then increase only while responses stay healthy. Increase the timeout under **Configuration > System > Timeout** if you see timeouts but no connection errors.

Check redirect behavior too. A chain of redirects costs multiple proxied requests per URL, which can double traffic against a metered endpoint. Crawl only HTML for an initial pass if traffic budget is tight.

## Separate proxy faults from target responses

The crawl overview and response code filters help identify what went wrong.

Screaming Frog's troubleshooting guidance recommends disabling the proxy temporarily when a site will not crawl, which isolates whether the network path is involved. Do that on a one-page test crawl, not on production monitoring.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Every URL fails to connect | Wrong host or port, firewall, or endpoint offline | Test with curl outside the SEO Spider |
| HTTP 407 on every URL | Credentials missing, wrong or not enabled | Tick **Use Proxy Credentials** and retype them |
| Many 429 or 503 responses | The target is rate limiting | Lower speed and threads |
| Timeouts on some URLs only | Slow exit or slow site | Raise the timeout and reduce concurrency |
| Every URL returns a block or CAPTCHA page | The site refuses requests from this address | Slow down, check the site's terms and ask the owner to allow your crawl |

## Rendering JavaScript pages through a proxy

The SEO Spider can render pages with a browser engine when you need to see JavaScript-generated content. Rendered crawls are much heavier than raw HTML crawls: each page loads subresources, scripts, and fonts, which counts against proxy traffic.

For JavaScript-heavy sites, run a raw HTML crawl first to count URLs, then a rendered crawl on a subset. Keep concurrency low, use a regional static endpoint when rendered content is localized, and exclude images and CSS in the rendered settings to save bandwidth.

## Geo-restricted crawls

If the purpose is to see pages from another country, match the proxy exit to the target market. A static residential endpoint in the target country gives consistent geolocation for the whole crawl, so internal links, hreflang annotations, and canonical tags resolve from one region.

A proxy changes the source address but not how the target site interprets your crawler identity. Keep the default identification or configure it transparently, and do not use a proxy to hide a crawler from site owners who have asked it to stop.

## FAQ

**Does Screaming Frog support SOCKS proxies?** The configuration panel is built around an HTTP proxy with optional basic authentication. If you only have SOCKS endpoints, use HTTP endpoints from your provider or run a local proxy converter.

**Why do I get 407 errors after the proxy worked yesterday?** Check whether the endpoint credentials changed, the billing period ended, or IP allowlisting was removed. Re-test the same line with curl to confirm.

**Can I set a different proxy per crawl?** The setting is application-wide in the configuration dialog. Change it between crawls, or run separate installations if you need parallel crawls through different regions.

**Does a proxy make my crawl anonymous?** No. It replaces the source IP, but cookies, headers, crawl rate, and robot behavior still identify the traffic.
