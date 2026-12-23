---
title: "How to Add a Proxy to an Isolated Browser Profile"
description: "Add a proxy to a browser profile: choose the protocol, enter host and credentials, save, and confirm the exit IP before browsing."
section: "multi-profile-browsers"
slug: "proxy-setup/multi-profile-browsers/add-proxy-to-isolated-browser-profile"
primary_keyword: "add proxy to browser profile"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://curl.se/docs/manpage.html"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=add-proxy-to-isolated-browser-profile"
related:
  - "backup-export-profile-proxy-mappings"
  - "browser-profile-bypass-lists-direct-routing"
  - "bulk-assign-proxies-multiple-browser-profiles"
  - "test-proxy-before-launching-browser-profile"
  - "proxy-authentication-types-browser-profiles"
  - "proxy-list-format-for-browser-profiles"
---

To add a proxy, open the profile's network or proxy settings, choose the protocol your endpoint serves, enter host, port, username, and password in their own fields, and save. Then launch that profile and check on an IP echo page that the address is the proxy's and not your own.

A multi-profile browser keeps cookies, local storage, extensions, and fingerprint settings separate for each profile. The network route is part of that separation: the proxy lives in the profile configuration, not in the browser window. This guide walks through adding one endpoint to one profile, using the field names that most profile managers share. Labels can differ slightly between products, so match on meaning rather than exact wording.

## What to collect before editing the profile

Have the connection details ready before you open the settings form. For a static residential or ISP endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=add-proxy-to-isolated-browser-profile), these come from the dashboard:

- Protocol: HTTP or SOCKS5, matching the endpoint.
- Host or IP address of the proxy gateway.
- Port number.
- Username and password, if authentication is by credentials.
- A note describing which account or region the profile belongs to.

Keep the provider page open in another window. Typing a host, port, and password from memory is the most common cause of a profile that will not connect.

## Typical fields in a profile editor

Open the profile in edit mode and find the network or proxy section. Most multi-profile browsers organize it like this:

1. **Enable or select a custom proxy.** Some products default to a direct connection; switching the mode to proxy usually reveals the remaining fields.
2. **Pick the proxy type.** Use the scheme listed by your provider. An HTTP proxy on port 8080 cannot be selected as SOCKS5 just because both options appear in a dropdown.
3. **Enter the host and port.** Put only the hostname or IP in the host field. Do not paste a full URL or `user:pass@` prefix there.
4. **Enter credentials.** Type the username and password into their own fields. If the interface has a single connection string field instead, use the format your provider documents, such as `protocol://user:pass@host:port`.
5. **Check optional routing settings.** Some editors expose remote DNS, UDP, or WebRTC controls. Leave them at the product default until you have confirmed the basic connection, then revisit them if your task needs leak prevention or UDP relay.
6. **Save the profile.** Changes are stored per profile, so a second profile using the same browser installation will not inherit this endpoint.

If the profile manager has a test or check button next to the form, run it before saving. A green result means the gateway accepted the connection, but it does not prove the exit address matches your dashboard, so verify separately after launch.

## Protocol selection in practice

HTTP and HTTPS proxies are simple and widely supported. For HTTPS destinations, the browser asks the proxy for a tunnel with `CONNECT`, then negotiates TLS with the destination. Because the target hostname is visible to the proxy and the tunnel is straightforward to debug, HTTP proxies are a good default for ordinary browser work.

SOCKS5 operates at a lower level and forwards TCP connections without interpreting HTTP. It can also support UDP through the `UDP ASSOCIATE` command, though server support varies. If a profile manager offers a choice between local and remote DNS for SOCKS5, remote DNS sends hostnames to the proxy for resolution and is often preferred when content or access depends on the proxy region. The tradeoff is that resolution failures then come from the proxy side rather than the local machine. See RFC 1928 for the protocol basics.

Do not mix schemes. A gateway listening for SOCKS5 on one port and HTTP on another needs the matching selection in the profile.

## Confirm the exit address before real work

Launch the profile and open an IP echo page, or run a request from the same network path if the product exposes a command-line test. Compare the displayed address, its country, and its autonomous system with the endpoint details in your provider dashboard and with your own direct connection.

If the addresses match, the profile may still be connecting directly, so check that the profile was actually launched with this configuration rather than a duplicate profile or a group default. If the country is wrong but the IP belongs to your provider, you may be looking at a different gateway or a rotating exit, which is worth resolving before you log into anything important.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| The profile rejects the address as soon as you save | A scheme, port, or `user:pass@` prefix was pasted into the host field | Keep only the hostname or IP there and move each other value to its own field |
| A second profile does not use the endpoint you just added | Proxy settings are stored per profile, and clones do not pick up later edits | Enter the endpoint in each profile that should use it, then check each one |
| The new profile opens with your own address | The mode was left on direct or on a group default, so the typed fields are not applied | Switch the mode to a custom proxy, save, relaunch, and check the IP again |
| The form check passes but the country is not what you expected | The check only shows that the gateway accepted the connection, or a different endpoint was entered | Compare the launched profile's address with the dashboard entry for that endpoint |
| Credentials copied from a table or PDF are refused | A trailing space or line break came with them | Trim the values or type them again |
| Two unrelated accounts show the same address | One endpoint was typed into both profiles | Give each its own endpoint and record the pairing |

## Keep a record of the assignment

Maintain a small table with profile name, proxy host, port, protocol, region, and the date it was assigned. That record pays off when an endpoint expires, when you need to check why two accounts saw the same address, or when a teammate takes over the setup. Static residential endpoints from ProxyJam are intended for tasks that benefit from an address that remains consistent; if you need a different model, review the available options and [pricing](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=add-proxy-to-isolated-browser-profile) before assigning endpoints in bulk.

## Quick check

- Protocol, host, port, username, and password are in the correct fields.
- The profile is saved and launched under the intended name.
- An IP echo shows the provider address and the expected region.
- The profile-to-endpoint mapping is written down.
