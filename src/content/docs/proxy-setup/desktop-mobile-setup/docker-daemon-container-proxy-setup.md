---
title: "Docker Proxy Settings: Daemon, Build, and CLI"
description: "Separate Docker daemon proxy settings for image pulls from container and build-time proxies, protect credentials from image layers, and set NO_PROXY."
section: "desktop-mobile-setup"
slug: "proxy-setup/desktop-mobile-setup/docker-daemon-container-proxy-setup"
primary_keyword: "docker proxy"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://docs.docker.com/engine/daemon/proxy/"
  - "https://docs.docker.com/engine/cli/proxy/"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "linux-desktop-proxy-setup"
  - "git-http-ssh-proxy-configuration"
  - "curl-proxy-configuration"
  - "embedding-proxy-in-application-code"
  - "n8n-proxy-configuration"
---

For `docker pull`, set the proxy on the daemon (`/etc/docker/daemon.json` on Linux, or the Proxies screen in Docker Desktop). For containers and builds, set it in `~/.docker/config.json` or pass `--env` and `--build-arg`, because they do not use the daemon's proxy setting.

Exporting `HTTP_PROXY` in your terminal does nothing when you run `docker pull alpine`. The `docker` CLI merely sends an API call over a local socket to the background `dockerd` service, which runs in its own service environment. Meanwhile, a running container has its own isolated environment variables, and `docker build` has build-stage rules of its own.

Treat Docker proxy configuration as three separate scopes so you only route what you intend through an enterprise gateway or a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/):

| Scope | What it controls | Where it is configured | Key format |
|---|---|---|---|
| **1. Docker daemon** | `docker pull`, `docker push`, registry auth | `/etc/docker/daemon.json` or systemd drop-in (or Docker Desktop GUI) | Kebab-case (`http-proxy`) |
| **2. Image builds** | `apt`, `apk`, `npm`, `pip` inside `RUN` steps | `docker build --build-arg` or `~/.docker/config.json` | Predefined `HTTP_PROXY` ARGs |
| **3. Containers** | Outbound HTTP/HTTPS calls made by your app | `docker run --env`, Compose `environment:`, or `~/.docker/config.json` | Upper & lower env vars / camelCase (`httpProxy`) |

Pay close attention to the JSON key casing in the table: `/etc/docker/daemon.json` expects **kebab-case** (`http-proxy`), whereas `~/.docker/config.json` expects **camelCase** (`httpProxy`). Mixing them up fails or gets silently ignored.

## Scope 1: Configure the Docker daemon (image pulls)

### Linux Docker Engine (`daemon.json`)

On Linux servers running Docker Engine directly, add a `"proxies"` object to `/etc/docker/daemon.json` (protect the file with `sudo chmod 600 /etc/docker/daemon.json` if the URL contains credentials):

```json
{
  "proxies": {
    "http-proxy": "http://user:pass@proxy.example.com:8080",
    "https-proxy": "http://user:pass@proxy.example.com:8080",
    "no-proxy": "localhost,127.0.0.0/8,registry.internal.example,.corp"
  }
}
```

Restart the daemon and confirm Docker loaded the proxy values:

```bash
sudo systemctl restart docker
docker info --format '{{.HTTPProxy}} | {{.HTTPSProxy}} | {{.NoProxy}}'
```

If you prefer a **systemd drop-in** (`/etc/systemd/system/docker.service.d/http-proxy.conf`, or `~/.config/systemd/user/docker.service.d/http-proxy.conf` for rootless Docker), watch out for percent-encoded characters in passwords: `systemd` expands single `%` specifiers, so every `%` in a URL-encoded password (such as `%23` for `#`) must be doubled to `%%23`, followed by `systemctl daemon-reload` and `systemctl restart docker`. Note that `daemon.json` takes precedence over systemd environment variables if both exist.

### macOS and Windows (Docker Desktop)

Docker Desktop runs `dockerd` inside a lightweight Linux VM and **ignores proxy keys written manually in `daemon.json`**. On macOS and Windows, open **Docker Desktop > Settings > Resources > Proxies**, toggle **Manual proxy configuration**, fill in Web Server (`HTTP`), Secure Web Server (`HTTPS`), and Bypass (`NO_PROXY`), and click **Apply & restart**.

## Scope 2: Pass proxies during `docker build` safely

Never write `ENV HTTP_PROXY="http://user:pass@..."` inside a `Dockerfile`. The `ENV` instruction permanently bakes your proxy URL and credentials into the image metadata (`docker inspect` and `docker history` expose them to anyone who pulls the image) and breaks containers later when they run on a network where that proxy does not exist.

Docker provides predefined build-time `ARG` variables (`HTTP_PROXY`, `http_proxy`, `HTTPS_PROXY`, `https_proxy`, `FTP_PROXY`, `ftp_proxy`, `NO_PROXY`, `no_proxy`, `ALL_PROXY`, `all_proxy`) that exist inside `RUN` steps and are **excluded** from the final image output:

```bash
docker build \
  --build-arg HTTP_PROXY="http://user:pass@proxy.example.com:8080" \
  --build-arg HTTPS_PROXY="http://user:pass@proxy.example.com:8080" \
  --build-arg NO_PROXY="localhost,127.0.0.1,.internal.example" \
  -t my-service:latest .
```

Verify that zero secrets leaked into the built image with:

```bash
docker inspect --format '{{json .Config.Env}}' my-service:latest
```

## Scope 3: Route container runtime traffic

### Per-container CLI or Compose (recommended for production)

Pass proxy variables explicitly only to the worker or scraper containers that need external routing, and always list sibling Docker Compose service names in `NO_PROXY` so internal microservice calls (`http://postgres:5432` or `http://api:3000`) do not get sent out to your external proxy:

```bash
docker run --rm \
  --env HTTP_PROXY="http://user:pass@proxy.example.com:8080" \
  --env HTTPS_PROXY="http://user:pass@proxy.example.com:8080" \
  --env http_proxy="http://user:pass@proxy.example.com:8080" \
  --env https_proxy="http://user:pass@proxy.example.com:8080" \
  --env NO_PROXY="localhost,127.0.0.1,api,redis,.internal" \
  --env no_proxy="localhost,127.0.0.1,api,redis,.internal" \
  curlimages/curl:latest -sS https://api.ipify.org
```

Set both names, with the same value, because runtimes disagree: Go reads uppercase first, while Python and Node.js prefer lowercase.

### Client-wide default (`~/.docker/config.json`)

If you want every new `docker run` and `docker build` invoked by your user to inherit proxy variables automatically (without restarting `dockerd`), add `"proxies"` using **camelCase** keys in `~/.docker/config.json`:

```json
{
  "proxies": {
    "default": {
      "httpProxy": "http://user:pass@proxy.example.com:8080",
      "httpsProxy": "http://user:pass@proxy.example.com:8080",
      "noProxy": "localhost,127.0.0.0/8,172.16.0.0/12,192.168.0.0/16,.internal"
    }
  }
}
```

Keep two behaviors in mind with `~/.docker/config.json`:

1. It applies only to **newly created** containers and builds; already-running containers keep their startup environment.
2. Variables injected from `config.json` are stored in cleartext inside each container's inspection metadata and survive `docker commit`, so prefer per-run `--env` or secret-mounted app configuration when handling production credentials.

Tested on 2026-12-24: Docker Engine 29.10.2, Compose 5.8.1 and Buildx 0.39.1 on Linux, against a local authenticated test proxy. The test covered image pulls, builds, containers and Compose, not Docker Desktop, rootless mode or the systemd drop-in.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `docker pull` ignores the proxy exported in your shell | The daemon, not your shell, fetches images | Configure `daemon.json` or a systemd drop-in and restart Docker |
| `daemon.json` proxy has no effect on macOS or Windows | Docker Desktop ignores it | Set it under **Settings > Resources > Proxies** |
| systemd drop-in variables are not applied | `daemon.json` proxy settings take precedence, or systemd was not reloaded | Keep one method; run `systemctl daemon-reload` and restart |
| Password with `#` or other special characters breaks in a drop-in | systemd treats `%` specially | URL-encode the character and double the percent sign, for example `%%23` |
| Container cannot reach a proxy on `127.0.0.1` | That address is the container itself | Use `host.docker.internal`, with `--add-host=host.docker.internal:host-gateway` on Linux. The proxy must also listen on the Docker bridge address, not only on `127.0.0.1` |
| Calls between Compose services return 502 or 503 | Service names are being sent to the proxy | Add them to `NO_PROXY` and `no_proxy` |
