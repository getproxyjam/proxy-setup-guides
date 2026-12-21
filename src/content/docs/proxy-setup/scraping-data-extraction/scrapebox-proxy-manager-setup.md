---
title: "Scrapebox Proxy Setup: Load and Test Proxies"
description: "Prepare proxy lines in the format Scrapebox accepts, test them in Proxy Manager, configure SOCKS flags, and tune threads for stable harvesting."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/scrapebox-proxy-manager-setup"
primary_keyword: "scrapebox proxies"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.scrapebox.com/proxy-harvester"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=scrapebox-proxy-manager-setup"
  - "https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=scrapebox-proxy-manager-setup"
related:
  - "curl-proxy-configuration"
  - "a-parser-proxy-checker-task-setup"
  - "screaming-frog-seo-spider-proxy-setup"
---

Scrapebox is a Windows desktop tool for search engine harvesting, URL collection, and related SEO tasks. Its proxy handling is built around a plain-text proxy list and a dedicated Proxy Manager window. Once you understand how the list is parsed, where SOCKS flags live, and what each test column means, most "proxies not working" reports resolve to a formatting or toggle mistake.

This guide walks through preparing endpoints from a provider such as ProxyJam, loading them into Scrapebox, testing them, and choosing connection settings that avoid throttling.

## Prepare the proxy list

Scrapebox reads one proxy per line. It accepts two layouts:

```text
203.0.113.10:8000
203.0.113.11:8000:username:password
```

The two-field form is for IP-authorized endpoints where the provider recognizes your public address. The four-field form adds username and password separated by colons. A hostname works in place of the IP address, which matters for gateways and for static residential endpoints presented as a hostname.

When you copy endpoint details from the [ProxyJam dashboard](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=scrapebox-proxy-manager-setup), keep the provider's displayed order of host, port, username, and password. Do not add spaces around colons or quotes around fields. If your list mixes IP-authorized and credentialed lines, split them into separate files so you can keep authentication behavior predictable.

For a static residential endpoint, the four-field form is typical:

```text
proxy.example.com:10000:user123:pass456
```

## Load proxies into Scrapebox

On the main Scrapebox window, find the **Select Harvester and Proxies** group. The proxy list box accepts pasted lines directly, or you can click **Edit** and paste there. Below the box, **Manage** opens the Proxy Manager.

Inside Proxy Manager:

1. Click **Load Proxies** and choose **Load from ClipBoard** or load a saved `.txt` file.
2. Confirm the list splits into IP, Port, User, and Pass columns with no stray characters.
3. Mark entries that use SOCKS if your provider supplies them, using the modify options in the manager. HTTP entries stay unmarked.
4. Run **Test Proxies** and review the grid.

Save the tested list back to the main window with **Save Proxies**, or export it to a file as a backup.

## Read the Proxy Manager test results

The tester fills several columns. Interpret them separately rather than treating every red row as a dead proxy.

| Column | What it checks | How to read it |
|---|---|---|
| Socks | Whether the entry is flagged as SOCKS | Should match the protocol of your endpoint |
| Anonymous Test Result | Whether the proxy hides your real IP from a test page | A failed anonymity check still means the proxy connects, but it reveals your address |
| Google Test Result | Runs a search query through the proxy and checks for results | Useful for Google harvesting; may fail on a healthy proxy if Google is challenging the exit |
| Speed | Response time in milliseconds | Set realistic thresholds; residential endpoints are slower than datacenter ones |
| Status | Overall pass or fail | Investigate failures by column rather than deleting immediately |

The Proxy Manager also supports a **Custom Test** where you specify a URL and a string that should appear in the response. This is more relevant than the Google test when you are scraping a specific directory or website. Configure it under the Proxy Manager's configuration options.

Scrapebox's built-in Proxy Harvester can pull public proxy lists, but public lists are unreliable and often already blocked. For production harvesting, static residential endpoints from ProxyJam are a more stable foundation, and you can still test them with the same manager.

## Turn proxies on and tune the harvester

After testing, tick **Use Proxies** on the main window. The label shows how many entries are loaded. Some add-ons, such as the Keyword Scraper, have their own **Use Proxies** checkbox in their window and need it enabled separately.

Connection settings live under **Settings > Connections, Timeout and Other Settings**. Start with a modest number of connections, a timeout around 30 seconds, and retries enabled. Raise threads only while error rates stay flat. With residential endpoints, speed varies, so a timeout that is too short marks working lines as failed and causes unnecessary retries.

If you use a rotating gateway that presents one line but changes exit IP behind it, untick automatic removal of failed proxies. A single slow response would otherwise remove your only line for the rest of the session. The tester shows one row per loaded line, so its result is a snapshot of one exit, not the whole pool.

## Common errors and fixes

**No Proxies enabled in harvester status.** The Use Proxies box is unticked or the main proxy list is empty. Load the list, tick the box, and restart the harvest.

**Every line times out.** Check protocol and port against provider documentation. A SOCKS endpoint tested as HTTP fails consistently. Verify the same line with curl from the host machine:

```bash
curl -x http://proxy.example.com:10000 -U "user123:pass456" --max-time 20 https://api.ipify.org
```

**HTTP 407 or authentication failure.** The username or password is wrong, the provider's billing period ended, or the list is using the two-field format when credentials are required. Confirm the account is active in the dashboard.

**Google test fails while the custom test passes.** Google is showing a consent or CAPTCHA page to that exit IP. This is a rate or reputation issue at the search engine, not a broken proxy. Lower connections, increase pauses, or use a larger static endpoint pool.

**Half of a mixed list fails.** SOCKS entries were not flagged, or HTTP entries were flagged as SOCKS. Check the S column and re-run the test.

**Harvest stalls after several minutes.** Too many connections share too few endpoints, or timeouts are too short. Reduce connections per proxy and keep the pool sized to the thread count.

## FAQ

**What format does Scrapebox use for proxies?** One per line, either `IP:port` or `IP:port:username:password`. Hostnames are accepted in place of IP addresses.

**Does Scrapebox support SOCKS5?** Scrapebox supports SOCKS proxies, and each entry must be marked as SOCKS in the list so the tester and harvester use the right protocol.

**Why do proxies that pass the anonymity test fail the Google test?** The Google test sends a real search query and checks for results. Google may return a CAPTCHA or consent page for an address that still connects fine to other sites.

**Can I use a single rotating gateway line?** Yes, but disable automatic proxy removal and remember that the test result reflects one exit address, not the whole pool. For predictable regional output, static residential endpoints are easier to reason about.
