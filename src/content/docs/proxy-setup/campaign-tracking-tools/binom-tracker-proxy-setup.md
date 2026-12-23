---
title: "Binom Tracker Proxy Settings: Supported Versions and Safe Workflow"
description: "Understand where Binom supports outbound proxies for ad account integrations, how to add one in v1, and how to test funnels with a browser proxy in v2."
section: "campaign-tracking-tools"
slug: "proxy-setup/campaign-tracking-tools/binom-tracker-proxy-setup"
primary_keyword: "binom proxy setup"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://docs.binom.org/facebook-integration.php"
  - "https://docs.binom.org/binom-protection-v2.php"
  - "https://docs.binom.org/faq-v2.php"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=binom-tracker-proxy-setup"
related:
  - "fiddler-classic-upstream-proxy"
  - "whatsapp-in-app-proxy-setup"
  - "windows-system-proxy-setup"
---

Binom is a self-hosted affiliate tracker with two major branches in active use, and proxy support differs between them. In Binom v1, the tracker can store proxy servers and attach them to ad account profiles so that integration requests to the ad platform leave from a chosen address. In Binom v2, the outgoing proxy form is not present; proxies belong in your browser or testing setup, while the tracker focuses on detection features such as Binom Protect. Knowing which version you run prevents a long search for a menu that is not there.

This guide summarizes the official documentation, explains a careful setup for the v1 feature, and describes a reasonable proxy workflow for v2.

## What the proxy does in Binom v1

According to Binom's official Facebook integration documentation, the tracker normally sends queries to the ad platform from the server where it is installed. The platform can treat those automated queries as logins, and logins from varying devices may look suspicious and cause access tokens to be refreshed or invalidated. Binom therefore lets you attach a proxy to the account profile used for the integration.

Key facts from the documentation:

- Proxies are managed under **Traffic Sources > Accounts > Proxies**.
- You can specify host, port, username, password, and protocol. Binom's examples include HTTP and SOCKS5 endpoints with credential authentication.
- Using a proxy is optional and is intended for the account integration path, not for visitor click traffic.
- The proxy carries tracker-to-platform API calls. Visitor traffic is recorded by the tracker's own server and does not pass through that proxy.
- The same official page warns that mobile proxy plans may have two timing behaviors: the interval a provider needs to change the IP, and a minimum time before the IP can change again. Those limits constrain how many accounts a single proxy can reasonably serve.

This feature belongs to Binom v1. If you are on v2 and cannot find the menu, check the version and the official documentation for your branch rather than following v1 screenshots.

## Add and use a proxy in Binom v1

1. Collect the host, port, username, password, and protocol from your provider. A static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=binom-tracker-proxy-setup) keeps the exit address stable over the billing period, which suits repeated API calls.
2. In Binom v1, open **Traffic Sources**, choose the ad source, open **Accounts**, then **Proxies**.
3. Create a new proxy entry. Give it a recognizable name that does not embed secrets, then enter the host, port, username, password, and protocol.
4. Save the entry and use the built-in **Check** function if your build offers it. In demo installs the check may report an inactive state even when the proxy works, so treat a failure as a prompt to verify, not as proof.
5. Open or create the ad account profile and select the saved proxy in its proxy field.
6. Link that account to the campaign through the integration settings.
7. Wait for the next scheduled cost or account sync and inspect the tracker logs or account status for errors.

Two operational tips from Binom's own documentation are worth repeating. First, register the ad platform developer application from the same proxy address you later attach in the tracker. Second, do not rotate exits for this path: the feature exists to provide a consistent network identity for automated integration requests, and a rotating address recreates the variability it is meant to reduce.

## Binom v2: proxies in the testing workflow

Binom v2 does not expose an outgoing proxy setting for ad platform accounts in the same way. Instead, proxies are commonly used on the testing side:

1. Copy the campaign URL from Binom.
2. Open it in a browser profile configured with a proxy in the target market. Use a dedicated browser profile so the proxy does not affect everyday browsing, and choose HTTP or SOCKS5 depending on what your browser and provider support.
3. Follow the redirect chain from the tracker to the landing page and offer. Check language, currency, and offer availability for that region.
4. Return to Binom and locate the test click in the click log or report. Confirm that geo data, device data, and cost fields look correct.

Proxies here help you see a campaign as a visitor in another market would. Respect the advertising platform's terms and the offer's compliance rules; do not use proxies to create misleading accounts, falsify attribution, or violate network policies.

## Binom Protect and your test traffic

Binom Protect, available in v2, includes VPN and proxy detection and datacenter detection. The official documentation lists modules such as VPN/Proxy, Datacenter, and VPN/ABUSE, and notes that these tags can be used as bot rule criteria. In practice, this means a test click sent through a datacenter proxy, or even some residential exits, may be labeled as a bot or proxy and routed to your bot path instead of the normal funnel.

When validating a campaign, read the clicklog entry to see which tags were applied. If your own test clicks are flagged, inspect the rule configuration rather than disabling protection blindly, and keep detection enabled for real visitor traffic.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| The proxy check fails in Binom v1 | The tracker server cannot reach the endpoint, the details are wrong, or the provider does not permit that server's IP | Test the same values with `curl` from the tracker server itself |
| The check reports inactive on a demo install although the proxy works | Demo installs may report it that way | Verify independently before changing the entry |
| Account sync returns authorization errors | The proxy rejects the requests or the ad platform is challenging the login | Test the proxy on its own, then review the platform's developer documentation |
| The saved entry does not connect | HTTP was entered as SOCKS5 or the reverse | Match the protocol issued for that port |
| Integration calls have gaps on a mobile proxy | The timing limits on IP changes that Binom documents for mobile plans | Use a static endpoint for this path |
| There is no proxy menu | The installation runs Binom v2, which does not have that outgoing form | Check the version and set the proxy in your browser or test client |
| Your own test clicks go to the bot path | Binom Protect tags the test connection as VPN, proxy, or datacenter and a rule acts on it | Read the tags in the clicklog and review the rule, keeping detection on for real traffic |

## FAQ

**Does Binom route visitor clicks through a proxy?** No. The v1 proxy setting applies to tracker integration queries for ad accounts; visitor clicks arrive at your tracker domain directly.

**Which Binom version supports the proxy form?** The official integration documentation describes v1. Check your installed version and current docs before changing settings.

**Which proxy type is best for the v1 integration?** A static, stable endpoint with credential authentication, such as a static residential (ISP) proxy from ProxyJam, fits the goal of consistent automated logins better than a rotating pool.
