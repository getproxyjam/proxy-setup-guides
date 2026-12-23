---
title: "How to Set Up a Proxy on Android over Wi-Fi"
description: "Configure Android's per-network Wi-Fi proxy, use ADB for global testing, and understand authentication and app coverage limits."
section: "desktop-mobile-setup"
slug: "proxy-setup/desktop-mobile-setup/android-wifi-proxy-setup"
primary_keyword: "android proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://developer.android.com/studio/run/emulator-networking"
  - "https://developer.android.com/reference/android/net/ProxyInfo"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=android-wifi-proxy-setup"
related:
  - "iphone-ipad-wifi-proxy-setup"
  - "samsung-galaxy-wifi-proxy-setup"
  - "linux-desktop-proxy-setup"
  - "linux-iptables-transparent-proxy"
---

On Android, edit the connected Wi-Fi network, set **Proxy** to **Manual**, then enter the hostname and port and save. The stock dialog takes an HTTP proxy only, with no username, password or SOCKS5 fields, and does not cover mobile data. If the proxy requires a password, Chrome asks for it in a sign-in prompt.

Tested on 2026-12-23: Android Settings and Chrome 133.0.6943.137, Android 16 emulator, against a local authenticated test proxy. The test covered the Wi-Fi dialog, the sign-in prompt, the ADB commands and the emulator flag, not manufacturer skins, mobile data or a physical phone.

Android exposes proxy configuration per saved Wi-Fi network rather than as a single phone-wide switch. The interface is plain: a host, a port, and a list of bypassed addresses. That simplicity covers most HTTP proxy testing, but it also means there are no credential fields and no SOCKS5 option in the stock dialog. Understanding those boundaries before you start saves a lot of debugging.

Stock Android steps below apply to Pixel and other AOSP-based devices. Samsung One UI and other manufacturer skins move the labels around; the underlying fields are the same. If you need a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=android-wifi-proxy-setup), have the host, port, and access method from your dashboard ready.

## Configure a Wi-Fi proxy in Settings

1. Connect the device to the Wi-Fi network you want to route.
2. Open **Settings > Network & internet > Internet** (older versions may say **Wi-Fi**).
3. Tap the gear icon beside the connected network, then the pencil (**Modify**) icon at the top right of **Network details**. On Android 16, long-pressing the network offers only **Share**, **Forget** and **Disconnect**.
4. Tap **Advanced options** to show the proxy controls.
5. Change **Proxy** from **None** to **Manual**.
6. Enter **Proxy hostname** and **Proxy port**. Do not include `http://` in the hostname field.
7. In **Bypass proxy for**, list hosts that should not use the proxy, separated by commas without spaces, for example `localhost,127.0.0.1,*.example.com`. A range such as `10.0.0.0/8` is not accepted: **Save** stays greyed out.
8. Tap **Save**.

![Android 16 Wi-Fi proxy dialog set to Manual with hostname 203.0.113.10, port 8080 and a comma separated bypass list](../../../../assets/screenshots/android-wifi-manual-proxy-dialog.png)

To turn it off, open the same dialog, set **Proxy** back to **None** and save.

## What the stock setting can and cannot do

The native form is an HTTP proxy. It works for browser traffic and apps that read `ProxyInfo` from the active network; Android's own note in the dialog says other apps may not use it. It has no username or password fields and no SOCKS5 selector. Chrome shows a **Sign in** prompt when the proxy requires a password, and the page loads after you sign in. If you need SOCKS5, or an app that does not prompt for proxy credentials, you have three options:

- Ask the provider for an HTTP endpoint that authenticates by allowlisted source IP.
- Use a third-party client or VPN app that accepts proxy credentials. Review its privacy policy, because it will see your traffic metadata or credentials.
- Run a local forwarder on a computer that authenticates upstream, and point the Android device at that forwarder.

Other limits are worth remembering. The Wi-Fi proxy does not apply to mobile data, so switching off Wi-Fi stops using it. Apps that use raw sockets, WebRTC, or their own network stack can ignore the system proxy. And a proxy attached to one SSID does not apply to other saved networks.

## Advanced testing with ADB

For automated test devices, you can set a global proxy from a connected computer:

```bash
adb shell settings put global http_proxy 192.0.2.10:8080
```

The value format is `host:port`. On Android 16, Chrome used the new proxy without a reboot, and Android filled in the `global_http_proxy_host` and `global_http_proxy_port` keys itself. Writing only those two keys had no effect until a reboot. To clear the proxy:

```bash
adb shell settings put global http_proxy :0
adb shell settings delete global global_http_proxy_host
adb shell settings delete global global_http_proxy_port
```

The global setting can conflict with a per-Wi-Fi proxy, so pick one approach while testing. This command sets no bypass list, which means local device services may try to reach the proxy.

## Android emulator

The Android Emulator also has its own command line flag, which works outside the guest settings:

```bash
emulator -avd Pixel_Test -http-proxy http://192.0.2.10:8080
```

The flag also accepts credentials, as `http://user:password@host:port`. The address is resolved on your computer, so use `127.0.0.1`, not `10.0.2.2`, for a proxy running on the same machine. It applies to the whole emulated device, even with no proxy set inside the guest.

## Verify the exit address

With the proxy disabled, open Chrome on the phone and visit `https://api.ipify.org`. Record the result. Enable the manual proxy, wait for Wi-Fi to reconnect, and reload the page. The address should change to the proxy's exit IP, which for a ProxyJam static residential endpoint is the fixed address shown in your dashboard. Also test a second app to see whether it honors the system proxy or connects directly.

If the browser shows an error page, look at the wording. A DNS failure for the proxy hostname usually means a typo or a captive DNS problem. A connection refused or timeout points to the wrong port or a provider firewall that has not allowlisted your current public IP. A sign-in prompt means the endpoint wants a username and password; if it keeps returning, check them.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Proxy fields are not visible | They are collapsed under **Advanced options** | Expand the options |
| **Save** is greyed out | **Bypass proxy for** contains spaces or an address range with `/` | Use comma separated host names or addresses |
| Page reports that the proxy hostname cannot be resolved | Typo, or `http://` was typed into the hostname field | Enter the bare hostname or IP |
| Sign-in prompt or 407 | The endpoint requires a username and password | Enter them in Chrome's prompt; for apps that do not prompt, use IP allowlisting or a client app |
| Proxy stays active after you tested with ADB | The global `http_proxy` setting persists | Run `adb shell settings put global http_proxy :0` |
| Emulator ignores the guest Wi-Fi proxy | It was started with `-http-proxy` | Restart the emulator without that flag |

## Practical setup checklist

- Join the correct SSID before editing the network.
- Use an IP or hostname your phone's DNS can resolve while on that network.
- Exclude the router, localhost, and any captive portal from the proxy.
- Confirm the provider allows connections from your current public IP if the endpoint uses IP allowlisting.
- Test with your primary browser and one native app.
- Remember to clear the proxy before leaving the lab network, especially on a phone that also uses banking or work accounts.

## FAQ

**Can I set a proxy for mobile data on Android?** Not with the Wi-Fi setting described here. Use a VPN-based app or an app-level proxy configuration.

**Does Chrome for Android have its own proxy settings?** Chrome follows the Android system proxy for the active network. It does not provide a separate proxy field in its standard settings.

**Why do some apps still show my real IP?** They bypass the system HTTP proxy, often because they use a custom networking library or direct sockets. Test the specific app before relying on the setup.

**Can I use a ProxyJam endpoint with username and password on Android?** The built-in Wi-Fi dialog has no credential fields, but Chrome asks for them in a sign-in prompt. For apps that do not prompt, use an IP-allowlist option if your dashboard offers one, or a local forwarder or client that supplies the credentials.
