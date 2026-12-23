---
title: "Win2Socks Proxy Setup for Windows Apps"
description: "Add a SOCKS5 or HTTPS proxy in Win2Socks, redirect Windows apps that ignore proxy settings by process, domain, or port, and verify routing with encrypted DNS."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/win2socks-transparent-proxy-windows"
primary_keyword: "win2socks"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.win2socks.com/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=win2socks-transparent-proxy-windows"
related:
  - "proxifier-proxy-rules-dns-setup"
  - "proxycap-proxy-rules-setup"
  - "v2rayn-windows-proxy-routing"
---

Install Win2Socks as administrator, add your SOCKS5 server, then create a rule that matches the program's process name and sends it to that server. It runs on 64-bit Windows 10 and 11 and is not supported inside virtual machines.

Win2Socks is a Windows client that makes applications use a proxy even when those applications have no proxy settings. It installs a kernel service and routes selected traffic through a local virtual interface, so games, store clients, updaters, and other programs can be sent through a SOCKS5, HTTPS, Shadowsocks, Trojan, or AnyTLS proxy. Rules can match a process, executable name, domain, IP address, or port, and it supports both TCP and UDP redirection.

This guide covers a plain SOCKS5 or HTTP(S) endpoint such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=win2socks-transparent-proxy-windows), how to build rules that capture only what you intend, and how to avoid the common driver and DNS issues. Win2Socks is a paid third-party product with a free trial; it is a client only and does not supply proxy servers. The vendor's site lists Windows 10 and 11 64-bit as supported, with no 32-bit or virtual machine support.

## Prerequisites and installation

Win2Socks requires a kernel driver service named `Win2SocksKernel`. The vendor FAQ lists three common reasons the service fails to load:

- Windows Memory Integrity (Core Isolation) is enabled. The FAQ states it is not compatible and suggests turning Memory Integrity off and restarting. That is a real security tradeoff; understand the risk and consider whether another routing tool suits your security requirements better.
- The machine is a virtual machine, which the vendor does not support.
- Antivirus software removed the driver as a false positive.

Run the installer with administrator rights. After installation, open the main window and confirm the service status is running before adding proxies. If Windows blocks the driver or the service does not start, resolve that first; rule changes will not help when the capture layer is inactive.

## Adding proxy servers

Open the server or proxy list and add a new entry. The exact labels differ slightly by version, but the fields are consistent:

| Field | What to enter |
|---|---|
| Type | SOCKS5, HTTPS, Shadowsocks, Trojan, or AnyTLS, matching your endpoint |
| Host | Proxy hostname or IP |
| Port | Assigned port |
| Username / Password | Endpoint credentials if authentication is required |
| Name | A recognizable label |

For a ProxyJam ISP endpoint, use the host, port, username, and password from the dashboard. The vendor page lists SOCKS5 and HTTPS but does not say how its HTTPS type talks to the proxy, so SOCKS5 is the clearer choice for a ProxyJam endpoint. Do not select Shadowsocks unless the server speaks that protocol.

Win2Socks includes batch testing for server availability and latency. Use it after adding an entry to see whether the endpoint is reachable from this machine. A failed test points to wrong credentials, a blocked port, or a protocol mismatch. A successful latency number is only the proxy connection test; it does not prove that the final destination will accept the proxy IP.

## Building redirection rules

The rule list determines which connections are captured. Each rule can match dimensions such as process name, full executable path, destination domain, destination IP, and port, and the action can send matching traffic through a chosen server, send it direct, or block it.

Start narrow:

1. Create a rule for one test application, matching its executable name and pointing at your proxy entry.
2. Leave all other traffic on the default direct behavior.
3. Launch the application and confirm in the connection list that its connections show the proxy path and the expected destination.
4. Widen the rule to additional apps or add domain and port conditions only after the first test works.

Broad rules covering every process can route Windows Update, local network discovery, and license checks through a remote endpoint, which causes confusing failures. If you want broad coverage, add explicit direct rules for private IP ranges and local domains above the catch-all rule, or use a process list that excludes system services.

UDP deserves separate attention. Win2Socks supports TCP and UDP redirection, but your proxy server must also support UDP relay for UDP traffic to pass. Many HTTP proxies tunnel only TCP. If a game or voice app fails through the proxy while browsers work, test a TCP-only rule for that app or remove UDP-heavy traffic from the proxy rule.

The network blocker uses the same rule criteria to drop matching traffic. That is useful for stopping an app's background telemetry or updates, but a blocking rule placed above a proxy rule will unexpectedly drop traffic the app needs. Review rule order after every change.

## Encrypted DNS

Win2Socks offers encrypted DNS with DNS over TLS, DNS over HTTPS, and DNS over QUIC. Enabling it sends DNS requests through an encrypted resolver rather than the plaintext UDP resolver provided by the local network. This reduces local visibility into queries and avoids some ISP resolver issues, but it is a separate setting from proxy routing. Check whether the resolver you pick is reachable from your network and whether it returns answers appropriate for your region. In transparent proxy products, DNS requests generated by the system before a rule matches can still leak to the local resolver, so verify actual behavior with a DNS leak test rather than assuming the toggle covers every process.

## Verification

With the proxy rule enabled and Win2Socks running:

1. In the target application, trigger a network action and watch the connection list. Confirm the connection appears with the proxy server and the destination you expect.
2. From a browser or `curl.exe`, request an IP echo endpoint such as `https://api.ipify.org`. Compare the address with the proxy IP in the ProxyJam dashboard.
3. Turn off the proxy rule or disable Win2Socks and repeat the check to confirm the difference.
4. On a clean test page, verify DNS resolver results match your intended path.
5. Check the Windows Event Viewer or the application log if the kernel service stops unexpectedly.

If the connection list is empty when the app clearly uses the network, the executable name or path may not match the rule, or the app may use a child process with a different executable. Match on the child process or use a broader process rule while testing.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `Service 'Win2SocksKernel' was not found on computer '.'.` | Memory Integrity is on, the machine is a virtual machine, or antivirus removed the driver | Weigh the security cost before turning Memory Integrity off; use a physical host; restore the driver by reinstalling |
| No websites or DNS after running Win2Socks | The vendor points to other VPN or network-modifying software | Close that software, reset the system network and reboot |
| Rule exists but the connection list stays empty | Process name differs, often a child process | Match the process that opens the connection |
| WSL traffic is not redirected | WSL needs extra setup | Follow the vendor FAQ: wsl-vpnkit, interception mode **All**, and a rule for `wsl-gvproxy.exe` |
| UDP app fails while browsers work | The proxy server does not relay UDP | Limit the rule to TCP traffic or use a server that supports UDP |

## When to choose it

Win2Socks is aimed at Windows apps that cannot be configured for proxies and at per-process control on a single machine. It is not a full VPN and does not encrypt traffic beyond whatever the proxy protocol provides. Keep a direct fallback and test after Windows feature updates, because driver compatibility can change. For current endpoint options, review [ProxyJam](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=win2socks-transparent-proxy-windows) plans, and use the tool only for lawful traffic that the target service permits.
