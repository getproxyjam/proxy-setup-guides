---
title: "Browser Profile Proxy Bypass Lists"
description: "Control which hosts skip a browser profile proxy: localhost, internal services, PAC rules, extension exceptions, and split-routing mistakes."
section: "multi-profile-browsers"
slug: "proxy-setup/multi-profile-browsers/browser-profile-bypass-lists-direct-routing"
primary_keyword: "multi-profile browser proxy"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "vless-proxy-routing-browser-profiles"
  - "backup-export-profile-proxy-mappings"
  - "bulk-assign-proxies-multiple-browser-profiles"
  - "add-proxy-to-isolated-browser-profile"
---

A bypass list names the hosts a browser profile reaches directly instead of through its proxy. Keep it to destinations that must stay local, such as `localhost` and specific internal hosts, and test one listed and one unlisted address after every change.

A profile proxy is rarely all-or-nothing. Developers need localhost and internal admin pages to stay direct while external sites go through the proxy. Browser extensions, PAC scripts, and operating system settings add bypass rules, and a stale exception can quietly send a work site out from the real address.

## What a bypass list does

A bypass list (also called a no-proxy list or proxy exception list) tells the browser or proxy client to skip the proxy for matching destinations. Entries can be hostnames, domain suffixes, IP ranges, or wildcard patterns, depending on the tool. The exact matching rules vary: some tools treat `example.com` as matching subdomains, others require a leading dot or wildcard.

Use bypass rules deliberately for destinations that should not go through the proxy: localhost, private network ranges, internal package registries, and a site that breaks when tunneled. Do not add a domain to the bypass list just because a request failed once. A direct fallback can make a broken proxy look like a working site while hiding the real routing problem.

## Localhost and private networks

Chromium-based browsers always send `localhost`, `127.0.0.1`, `::1` and link-local addresses direct, even with an empty bypass list ([implicit bypass rules](https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md#Implicit-bypass-rules)). Private ranges such as `192.168.0.0/16` and `10.0.0.0/8` are not on that list: add them yourself if the profile should reach a router or a local server. If `localhost` goes to a remote proxy, local development servers stop working or expose local services on a route they should never take. In Chromium only the special entry `<-loopback>` turns this protection off, so do not add it without a reason.

Similarly, internal company hostnames and VPN-only services usually need direct routing. If the profile is meant to be isolated from the local network, leaving internal names out of the bypass list is not enough; use a separate OS account or machine with no access to those resources.

## PAC files and scripted routing

A proxy auto-config (PAC) file runs JavaScript to choose a proxy for each URL. It is powerful and hard to audit. A typo, a stale test rule, or a broad `DIRECT` fallback can send an important site direct without any visible warning. If a browser profile imports or applies a PAC script, open the script, list its rules, and test the specific URLs that matter. Prefer explicit per-profile proxy settings over a shared PAC file when the workflow is small.

In managed browsers, a policy may force a PAC URL or block user overrides. Check the browser's policy page before assuming the profile setting is active.

## Extension-level overrides

Proxy extensions often have their own rules, profiles, and "system proxy" mode. Two layers can conflict: the browser profile points to ProxyJam or another provider, while an extension installed across all profiles switches certain sites to direct or to a different proxy. Audit which extensions are enabled in the profile, whether they are installed for all profiles, and whether an extension has a bypass list of its own.

If the browser supports per-profile extensions, install the proxy extension only where it is needed. Otherwise disable it in profiles that use a native proxy setting.

## Test the host that matters

Testing only `https://example.com` does not prove that a client portal or internal tool stays on the intended path. Run checks for each category:

- A public external site should show the proxy exit address.
- `localhost` and a local service should answer directly and never appear in proxy logs.
- An internal hostname should resolve and connect according to policy.
- A domain in the bypass list should show the direct address, confirmed on purpose.
- A domain not in the list should never fall back to direct unless that is the documented behavior.

Use the browser's developer tools Network panel or a proxy log to confirm which requests created tunnels. A page can load mixed content: the main document through the proxy and some subresources direct. Look at the domains, not only the page title.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| Local development pages stop loading in a proxied profile | Loopback or local names are being sent to the proxy | In Chromium, remove `<-loopback>` from the bypass list; localhost is direct without extra entries. In other tools, add `localhost`, `127.0.0.1` and `::1` to the direct rules |
| A public site shows your own address | A broad wildcard, a `DIRECT` fallback in a PAC file, or an extension rule matches it | Find the matching rule, narrow or remove it, and relaunch the profile |
| An entry for a domain has no effect on its subdomains | The tool matches exact hostnames unless a dot or wildcard is used | Write the pattern in the syntax that tool documents and test a subdomain |
| The page loads through the proxy but some content arrives directly | Subresources come from other domains that match a bypass rule | Check request domains in the Network panel and review the list against them |
| Profile settings are ignored altogether | A managed policy or installed extension controls routing | Read the browser's policy page and the extension list before editing the profile |

## Keep the list small and reviewed

Store the bypass list with the profile assignment map and review it when the proxy or workflow changes. Remove exceptions that no longer have a reason. A short list of localhost, private ranges, and one internal domain is easier to trust than a long legacy list copied from a former employee's machine.

If you only need a stable exit for public web work, keep local development separate from the proxied profile and let the profile send all public traffic through the endpoint, such as a static residential [ProxyJam](https://proxyjam.com/isp-proxies/) address. That reduces the number of rules that can go wrong.
