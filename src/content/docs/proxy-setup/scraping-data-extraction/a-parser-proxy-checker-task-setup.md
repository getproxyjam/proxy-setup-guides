---
title: "A-Parser Proxy Setup: Checkers and Tasks"
description: "Add proxies to A-Parser through a proxy checker, test them, assign the checker to tasks, and troubleshoot auth, DNS, and dead-proxy handling."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/a-parser-proxy-checker-task-setup"
primary_keyword: "a-parser"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://a-parser.com/docs/en/getting-started/proxy-settings"
  - "https://a-parser.com/docs/en/guides/proxy-checkers"
  - "https://a-parser.com/docs/en/guides/config-txt"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=a-parser-proxy-checker-task-setup"
related:
  - "scrapebox-proxy-manager-setup"
  - "python-requests-rotating-proxy-pool"
  - "screaming-frog-seo-spider-proxy-setup"
---

A-Parser is a desktop scraping platform with prebuilt parsers for search engines, marketplaces, and SEO metrics. Its proxy model is different from tools that take a flat list on the main screen: proxies are loaded and tested by a **proxy checker**, and tasks then reference that checker. Understanding this two-layer design prevents most setup confusion.

This guide walks through creating a proxy checker for endpoints from a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=a-parser-proxy-checker-task-setup), checking the live count, and tuning task settings.

## How proxy checkers work

A proxy checker is a background module with its own working folder. It loads proxies from a local file or from remote source URLs listed in `sites.txt`, tests them against a target, and maintains a live proxy list that tasks consume. You can run several checkers at once, for example one for HTTP datacenter endpoints and another for static residential ones, and assign different checkers to different tasks.

A-Parser supports HTTP, SOCKS4, and SOCKS5 proxies, username and password authentication on all three, domain proxies in `domain:port` or `login:pass@domain:port` forms, and multithreaded loading from external source URLs.

## Step 1: Open the Proxy Checker section

In the A-Parser interface, open the **Proxy Checker** tab from the main menu. This tab lists configured checkers, shows a graph of alive proxies, and lets you add, edit, enable, or disable a checker.

Click **Add checker** and give it a descriptive name, for example `proxyjam-isp-http`.

## Step 2: Choose the source

You have two options for getting lines into the checker:

**Local file.** Point the checker at a text file in its working directory containing one proxy per line. This is the cleanest option for purchased static endpoints that do not change during the billing period.

**Remote URL list.** Put source URLs into `sites.txt` in the checker's working directory. A-Parser downloads them, extracts proxy lines, and can use custom regular expressions to parse nonstandard formats.

For a provider-supplied list, paste the lines in plain text:

```text
203.0.113.20:8080:username:password
203.0.113.21:8080:username:password
```

Lines without credentials, `IP:port`, work when your public address is allowlisted by the provider.

## Step 3: Select protocol and checking options

In the checker settings, set the proxy type to match what you bought. Use HTTP for standard HTTP or HTTPS proxies, or SOCKS5 for SOCKS endpoints. If you select a combined HTTP and SOCKS5 mode, understand that it represents a checking order rather than a magic protocol detector; setting the exact type avoids unnecessary retries.

Set authentication options if your lines include credentials. For endpoints that are fixed and already verified outside A-Parser, you can enable **No check proxies** so the checker passes lines straight through without a test. That is useful when a provider meters every request or when the test target is unreliable.

For endpoints that may go offline, keep checking enabled and set a reasonable concurrency and timeout. The default preset for SOCKS and HTTP checkers can be tuned separately in the settings.

## Step 4: Verify the live count and inspect results

Save the checker and return to the **Proxy Checker** tab. Make sure the checker is enabled. The **Total alive** field should be greater than zero. If it stays at zero, open the working directory and confirm the file contains lines in the expected format, then inspect the checker log for download or parse errors.

The checker can export tested proxies to a file. Save the aliveness list before you move on so you have a snapshot for debugging.

## Step 5: Assign the checker to tasks

Open the task in the **Task Editor**. In the task's proxy settings, select the checker you created rather than pasting proxies directly. That links the task to the live list, so proxies removed by the checker stop being used automatically.

A-Parser lets a single task use multiple proxy sources, and you can separate sources by type across tasks. Within task settings, choose how proxies are reused. For tasks that do not maintain site sessions, random selection spreads load. For multi-step tasks where a session matters, keeping the successful proxy reduces interruptions.

## DNS behavior

A-Parser exposes a configuration option `proxies_dns_local` in `config.txt`:

| Value | Behavior |
|---|---|
| 0 | Resolve DNS through the proxy |
| 1 | Resolve DNS locally |
| 2 | Resolve locally and always use the connect method for HTTP proxies |

For geo-targeted parsing or when local DNS leaks your region, value 0 is usually appropriate. Use 1 if the proxy cannot resolve names or if internal hostnames must resolve on the local network.

## Troubleshooting

**Total alive is zero after saving.** The checker is disabled, `sites.txt` is empty or malformed, the local file path is wrong, or the protocol does not match the endpoints. Check the working directory path shown in the checker settings.

**Authentication errors on every attempt.** Verify the line order matches `IP:port:login:password` or the provider's supported format. If the provider uses `login:pass@ip:port`, update the line format or the checker parser. Confirm the username and password do not contain extra spaces.

**Some endpoints pass, others fail.** Static residential endpoints can be slower than datacenter ones. Raise the checker timeout before deleting slow lines, and check that the failing lines belong to an active billing period.

**Task returns empty results even though proxies are alive.** The target may be blocking the exit IP. Run one query manually through the same endpoint with curl and compare the response.

## Keep endpoint hygiene

Do not mix endpoints from multiple regions in one checker if a task needs a specific country. Create separate checkers such as `proxyjam-isp-de` and `proxyjam-isp-us`, and assign the matching checker per task. This keeps geolocation predictable and makes troubleshooting simpler.

Check your provider dashboard for remaining traffic and expiry before starting large batches. Respect target sites' terms of service and rate limits; proxy rotation distributes requests but does not remove rate limits or grant access to restricted content.

## FAQ

**Do I paste proxies directly into a task in A-Parser?** Tasks reference a proxy checker. Configure the checker with your source, then select it in the task's proxy settings.

**Can A-Parser use HTTP and SOCKS proxies in the same project?** Yes. Create one checker per protocol and assign each to the relevant tasks.

**Why should I use a local file instead of a remote list?** For purchased static residential endpoints, lines rarely change. A local file avoids download failures and does not consume requests on a source URL.

**What is `proxies_dns_local`?** It controls whether hostnames resolve through the proxy or locally. Set it in `config.txt` according to your targeting and DNS requirements.
