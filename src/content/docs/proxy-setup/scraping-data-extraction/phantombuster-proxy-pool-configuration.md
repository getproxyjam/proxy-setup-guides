---
title: "PhantomBuster Proxy Setup and Proxy Pools"
description: "Assign internal, pooled, or single HTTP proxies to PhantomBuster Phantoms, match proxy location to the account, and fix common connection failures."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/phantombuster-proxy-pool-configuration"
primary_keyword: "phantombuster proxy"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://support.phantombuster.com/hc/en-us/articles/360015109079-How-to-Fix-the-Can-t-Connect-Through-This-Proxy-Error"
  - "https://support.phantombuster.com/hc/en-us/articles/360010769599-How-to-Use-a-Proxy-with-PhantomBuster"
  - "https://support.phantombuster.com/hc/en-us/articles/360015109079-Managing-Issues-With-Your-Proxy-Setup"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=phantombuster-proxy-pool-configuration"
related:
  - "python-requests-rotating-proxy-pool"
  - "scrapebox-proxy-manager-setup"
  - "a-parser-proxy-checker-task-setup"
---

In PhantomBuster, open a Phantom's **Setup > Advanced settings > Proxies** and choose the built-in proxy, a saved external pool, or a single HTTP address with username and password. External endpoints must use login authentication, because Phantoms run on PhantomBuster's servers.

PhantomBuster runs automations, called Phantoms, on its own cloud servers, so target sites see a PhantomBuster datacenter address unless you attach a proxy. Because proxies are configured per Phantom rather than per subscription plan, you can keep a sales prospecting Phantom on a stable address while giving a local-leads Phantom an endpoint in another country.

This guide covers the three proxy modes, how to add endpoints from a provider such as ProxyJam, and what to check when a run logs a proxy error.

## Where proxy settings live

Open the Phantom's card, click the three-dot menu, and choose **Setup**. In the left sidebar, scroll to **Advanced settings** and open the **Proxies** tab. The same panel appears as an optional step when you create a new Phantom. Proxies are off by default.

The Proxies tab offers three choices:

| Mode | Best for | What you enter |
|---|---|---|
| PhantomBuster proxy | Quick setup with a built-in location | Pick a region and choose whether to keep the same fixed IP while available |
| External proxy pool | Reusing credentials across several Phantoms | A named pool saved in your workspace |
| HTTP | A one-off endpoint for a single Phantom | Address, Username, Password |

PhantomBuster's internal proxies are hosted in a small set of regions: Québec in Canada, Hauts-de-France in France, England in the United Kingdom, Virginia, and Oregon in the United States. If your workflow needs an exit in another country, use an external proxy.

## Creating a reusable proxy pool

Pools live at the workspace level, so you enter credentials once and assign them to any Phantom.

1. In the PhantomBuster dashboard, hover over your name and open **Technical > Proxies**.
2. Click **New proxy pool** and give it a name that describes the region or purpose, for example `proxyjam-de-isp`.
3. Paste the provider's connection details. PhantomBuster expects the standard host, port, username, and password fields.
4. Open each Phantom's **Advanced settings > Proxies** tab, choose **Random proxy from pool**, and select the saved pool.
5. Save settings and run the Phantom once to confirm the connection.

For a single Phantom, choose **HTTP** instead and paste the address with its port, then the username and password.

### Credential format warning

PhantomBuster's documentation warns that usernames and passwords containing characters such as `@` or `#` can cause a Phantom to malfunction. When you order proxies from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=phantombuster-proxy-pool-configuration), check the generated credentials in your dashboard before pasting them into PhantomBuster. If a credential contains a reserved character and your provider allows regenerating credentials, generate a value without it.

Phantoms run in the cloud, so IP allowlisting tied to your office address will not work. Use username and password authentication for external endpoints.

## Matching proxy location to the workflow

Location matters whenever the target platform ties sessions to a geography.

- **LinkedIn:** Match the proxy country to the country where the account usually signs in. A sudden login from another continent can trigger an email challenge or session disconnect. A static residential endpoint is a better fit than a rotating one.
- **Google Maps and local directories:** Search results depend on where the request originates. Use an endpoint in the target city or country so listings match the market you are researching.
- **Facebook:** PhantomBuster recommends keeping the connection location consistent to reduce login alerts.
- **Instagram:** PhantomBuster advises against proxies for Instagram Phantoms because rotating or random addresses often cause session validation errors. If you see an "Invalid session cookie" error, remove the proxy and reconnect the session cookie.

For account-bound workflows, a static residential (ISP) proxy keeps one address for the life of the endpoint, reducing location-change signals compared with rotating gateways.

## Diagnosing "Can't connect through this proxy"

When a Phantom ends with a proxy connection error, work through these checks in order.

### 1. Verify the endpoint outside PhantomBuster

Test the proxy from a terminal before changing Phantom settings:

```bash
curl -x http://user:pass@proxy-host:port --max-time 15 https://api.ipify.org
```

If curl returns an IP in the expected country, the proxy works and the problem is in what you entered in PhantomBuster. If curl fails, check the host, port, credentials, and whether your provider requires account authentication.

### 2. Confirm the address includes the port

In single HTTP mode, the **Address** field expects host and port together. A missing port produces an immediate connection error.

### 3. Check which proxy type is selected

External providers generally supply HTTP proxies for PhantomBuster. Pasting an HTTP endpoint while another mode is selected, or choosing an empty pool, prevents connection.

### 4. Remove special characters from credentials

The username and password fields are the most common source of silent failures. Regenerate credentials without `@`, `#`, or spaces if the provider supports it.

### 5. Check traffic and expiry

If the proxy passes a manual test but the Phantom fails, confirm in your provider dashboard that the endpoint is active and has remaining traffic or an unexpired billing period.

### 6. Look for VPN or local network conflicts

PhantomBuster's troubleshooting guide notes that a VPN on the same network can cause connection instability. Disable it temporarily while testing.

### 7. Disable the proxy to isolate the fault

If a run still fails without a proxy, the issue is the workflow, the target site, or the session cookie rather than the network path. Compare the run log with a proxy-free run before contacting support.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `Can't connect through this proxy` | Wrong address, port or login, or the endpoint is inactive | Test with curl, then work through the checks above |
| The connection error appears at once in single HTTP mode | The port is missing from **Address** | Enter `host:port` |
| Login fails with a password containing `@` or `#` | PhantomBuster warns these characters can break a Phantom | Use credentials without them |
| Instagram reports an invalid session cookie | PhantomBuster advises against proxies for Instagram Phantoms | Remove the proxy and reconnect the cookie |

## Running multiple Phantoms without mixing sessions

Create separate pools when you manage more than one account on the same platform. Assign one static endpoint per account and keep the mapping in a configuration file. Avoid assigning a rotating gateway to a login-based Phantom unless the provider supports sticky sessions, because an IP change mid-run can drop the session.

Avoid sharing one endpoint between two high-volume Phantoms at the same time. Concurrency on one address can trip target rate limits and look like a proxy failure.

## FAQ

**Do I need a proxy for every Phantom?** No. Proxies are optional and most useful for location-sensitive platforms or when you manage multiple sessions. Static content tasks often run fine without one.

**Can I use IP whitelisting with PhantomBuster?** No, because Phantoms execute on PhantomBuster's servers rather than your machine. Use username and password authentication.

**Does my subscription plan limit how many proxies I can use?** PhantomBuster's documentation states proxies are set per Phantom and are not limited by plan.

**Will a proxy prevent account restrictions?** No proxy guarantees this. It can make the connection location consistent, but platform policies and request volume still matter.
