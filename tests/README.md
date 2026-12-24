# Guide tests

`tests/run.sh` runs the code blocks of the guides in Docker against a throwaway authenticated proxy. It needs Docker, `python3` and network access. Logs land in `tests/results/`. A failed case is run once more before it counts, because the cases reach real registries.

| Command | What it does |
|---|---|
| `tests/run.sh` | All cases on the pinned versions |
| `tests/run.sh go php` | Selected cases |
| `LATEST=1 tests/run.sh` | All cases on the newest versions |
| `PST_PREFIX=other tests/run.sh` | Separate container, network and image names for a parallel run (lowercase only; use a second copy of the repository, because runs share `tests/.gen`) |

The `iptables-transparent` and `docker-proxy` cases run with `--privileged`: the first builds its own network namespaces, the second its own Docker daemon. All rules and settings they change stay inside the container.

## Pinned and latest

Each guide says "Tested on" a date and exact versions. The default run keeps those versions, so the statement can be reproduced. A pinned run cannot notice a new release, so the monthly workflow (`.github/workflows/guide-tests.yml`) sets `LATEST=1`. It never edits the guides: "Tested on" stays a record of that date.

With `LATEST=1`:

- Floating: the pip and npm libraries and tools, Playwright, Puppeteer, Selenium, geckodriver, the NuGet packages, Go, the newest JDK, PHP, n8n, and the Python, Node.js and Debian images (with their APT packages).
- Held to a release line: JDK 21 (the guide names that LTS) and .NET SDK 10.0 (the examples target `net10.0`). Both still take patch releases. The Docker case stays on `docker:29-dind`, and the transparent-proxy case on mitmproxy 12.3.2.
- Pinned: the proxy, echo and SSH server images. They are the test bench, not what the guides describe.

A red latest run with a green pinned run points to an upstream change. Fix the guide or the case, and update "Tested on" only for what you then ran. When a new .NET or JDK LTS ships, change the case by hand.

## Scheduling

GitHub disables scheduled workflows in a public repository after 60 days without repository activity; re-enable it on the Actions tab ([GitHub docs](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows)).
