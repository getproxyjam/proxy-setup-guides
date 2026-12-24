---
title: "WhatsApp Proxy Setup for iOS and Android"
description: "WhatsApp's proxy setting needs a TCP proxy that forwards to WhatsApp, not an HTTP or SOCKS5 proxy. Set it up on Android or iOS and fix connection problems."
section: "messaging-apps"
slug: "proxy-setup/messaging-apps/whatsapp-in-app-proxy-setup"
primary_keyword: "whatsapp proxy"
search_intent: "navigational"
last_reviewed: "2026-12-24"
sources:
  - "https://github.com/WhatsApp/proxy"
  - "https://faq.whatsapp.com/520504143274092"
  - "https://github.com/WhatsApp/proxy/blob/main/FAQ.md"
  - "https://faq.whatsapp.com/general/security-and-privacy/end-to-end-encryption/"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "viber-built-in-proxy-setup"
  - "telegram-mtproto-socks5-proxy"
  - "android-wifi-proxy-setup"
---

WhatsApp's built-in proxy setting is under **Settings > Storage and data > Proxy**. It needs a server that forwards raw TCP to WhatsApp, such as one running WhatsApp's open source proxy. An ordinary HTTP or SOCKS5 proxy does not work there, and calls are not supported while a proxy is in use.

That also means an HTTP or SOCKS5 endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/) will not work in this field. To send WhatsApp traffic through such an endpoint, use a device-level client or, for WhatsApp Web, a browser profile with its own proxy.

## Where to find the proxy setting

Labels vary slightly by app version.

**Android**

1. Open WhatsApp, tap the three-dot menu, then **Settings**.
2. Tap **Storage and data**, then **Proxy**.
3. Choose to set up a proxy and enter the hostname or IP address of a WhatsApp proxy. Chat and media ports can be set too.
4. Confirm with the check mark. The app shows a status message when the connection succeeds.

**iOS**

1. Open WhatsApp and go to **Settings**.
2. Tap **Storage and Data**, then **Proxy**.
3. Turn the proxy on, enter the address and save.

If the Proxy item is missing, update WhatsApp from the official store and check for device management restrictions. Do not install modified builds to get it.

## What server the setting expects

WhatsApp states that it supports only TCP proxying: the server copies bytes to WhatsApp and does not speak HTTP or SOCKS. You can run Meta's published proxy image (`facebook/whatsapp_proxy`) on your own host or use an address from an operator you trust. When you enter only a host, the app connects to port `443`. Ports `80` and `5222` are also used, and `587` or `7777` carry media.

## Run your own WhatsApp proxy

You need a server with a public IP address and Docker. The server itself must be able to reach WhatsApp.

1. Start Meta's image. Its README recommends exposing only ports `443` and `587` when the server has a public address, which is enough for messages and media:

   ```bash
   docker run -d --name whatsapp-proxy --restart unless-stopped \
     -p 443:443 -p 587:587 \
     -p 127.0.0.1:8199:8199 \
     facebook/whatsapp_proxy:latest
   ```

   Port `8199` is a statistics page. The command binds it to `127.0.0.1`, so it is not open to the internet.

2. Allow inbound TCP `443` and `587` in the server's firewall and in the cloud provider's firewall.
3. Check that the container is running:

   ```bash
   docker ps --filter name=whatsapp-proxy
   curl -sI http://127.0.0.1:8199
   ```

   `docker ps` should show `healthy` after a short start, and `curl` should return `200`. The page itself is plain, unstyled HTML:

   ![WhatsApp proxy statistics page on port 8199 with connection and session counters](../../../../assets/screenshots/whatsapp-proxy-statistics-page.png)

4. In WhatsApp, enter the server's IP address or domain name as the proxy host. Leave the chat port at `443`, and set the media port to `587` if the app asks for one.

To view the statistics page from your computer, forward the port over SSH and open `http://127.0.0.1:8199`:

```bash
ssh -L 8199:127.0.0.1:8199 user@your-server
```

To remove the proxy, turn it off in WhatsApp first, then run `docker rm -f whatsapp-proxy`.

## What the proxy can and cannot see

Messages stay end-to-end encrypted, so the proxy operator does not get their content. The operator does see your IP address, connection times and traffic volume. Treat addresses published by strangers with care. A proxy does not change your phone number or profile, and you remain responsible for WhatsApp's terms and local law.

## Turn the proxy off

Open **Settings > Storage and data > Proxy** again and switch the proxy off. WhatsApp goes back to a direct connection, and calls become available again.

## Verify that WhatsApp uses the proxy

1. Turn the proxy on and check the status message.
2. Send a message to a second device and wait for the delivery check marks.
3. If you run the proxy, open `http://127.0.0.1:8199` on the server to read its statistics and confirm a new connection.

Tested on 2026-12-24: Meta's `facebook/whatsapp_proxy` image in Docker on Linux. The test covered the start command, the health check and the statistics page, not a connection from WhatsApp on a phone.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| The proxy stays unconnected with an HTTP or SOCKS5 endpoint | The field needs a TCP forwarder to WhatsApp | Use a WhatsApp proxy, or remove the setting and use a device-level client |
| A self-hosted proxy is unreachable from the phone | Host or cloud firewall blocks the ports | Open the ports and check `docker ps` |
| Remapping the server's port 443 stops the connection | The app expects TLS on 443 and no TLS on other ports | Keep container port 443 mapped to 443 |
| Calls are unavailable | WhatsApp does not support calling while you use a proxy server | Turn the proxy off to call |
| Other apps cannot connect | The setting affects only WhatsApp | Check the phone's Wi-Fi or mobile settings |

## WhatsApp Web and desktop

WhatsApp Web runs in a browser and follows the browser or system proxy, not the phone's setting, so give that browser profile its own proxy. Use HTTP if the proxy needs a password in Chrome, which does not support SOCKS5 authentication. Do not assume a desktop app follows either setting; test it.

## FAQ

**Can I enter a SOCKS5 or HTTP proxy in WhatsApp?** No. The field accepts only a server that forwards TCP to WhatsApp. For an HTTP or SOCKS5 endpoint, use a device-level client such as [Super Proxy](../../proxy-routing-tunneling/super-proxy-android-app-setup/) on Android or [Shadowrocket](../../proxy-routing-tunneling/shadowrocket-proxy-server-setup/) on iOS.

**Does the proxy also change my IP address in other apps?** No. The setting applies to WhatsApp only.

**Can the proxy owner read my messages?** No, messages stay end-to-end encrypted. The owner can see your IP address and when you connect.

**Do I need to build the image myself?** No. Meta publishes a ready image on Docker Hub. Build from the repository only if you want to customize it.
