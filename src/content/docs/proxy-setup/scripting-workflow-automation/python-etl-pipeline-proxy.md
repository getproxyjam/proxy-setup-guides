---
title: "Python ETL Pipeline: Proxy Setup and Retries"
description: "Design a reliable Python ETL pipeline, decide which stages need a proxy, and add retries, logging, idempotency, and exit IP checks."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/python-etl-pipeline-proxy"
primary_keyword: "etl pipeline python"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://docs.python.org/3/library/sqlite3.html"
  - "https://requests.readthedocs.io/en/latest/user/advanced/"
  - "https://docs.python.org/3/library/logging.html"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "embedding-proxy-in-application-code"
  - "python-json-dumps-proxy-payloads"
  - "run-python-script-from-terminal"
---

Set the proxy on the `requests.Session` used by the extract step, give every call a timeout, and keep transform and load independent of it. A `407` from the proxy should stop the run, because retrying will not fix the credentials.

Tested on 2026-12-23: the session and load examples with requests 2.34.2 on Python 3.14.11 and SQLite 3.46.1 (python:3.14.11-slim), against a local authenticated test proxy.

An ETL pipeline moves data from sources into a destination in three phases: extract, transform, and load. In Python, the glue is usually a scheduler, an HTTP client for APIs, a dataframe library or plain functions for cleaning, and a database driver for writing results. Proxies are not part of every pipeline. They matter when an extract call must leave from a controlled network location, when a source applies regional routing, or when an organization requires outbound HTTP to pass through an egress gateway.

## Define the contract first

Before choosing libraries, write down what one run must guarantee. For example: each batch has a stable `run_id`; extracted records are landed in a staging table with a unique key; a rerun replaces that batch rather than duplicating it; failures are reported with the source, stage, and status code. These decisions shape how proxy errors should be handled. A `429` or `503` from the source may be retried with backoff. A `407` from the proxy is a configuration problem and should stop the run loudly.

A minimal project layout helps:

```
etl/
  config.py
  extract.py
  transform.py
  load.py
  run.py
```

## Extract: HTTP calls and proxy scope

Most extract steps in Python use `requests`, `httpx`, or a vendor SDK built on one of them. Pass the proxy explicitly at the client level so every call in the stage uses the same route.

```python
import os
import requests

session = requests.Session()
session.trust_env = False  # otherwise HTTP_PROXY and HTTPS_PROXY override session.proxies
session.proxies = {
    "http": os.environ["ETL_PROXY_URL"],
    "https": os.environ["ETL_PROXY_URL"],
}
session.headers["User-Agent"] = "my-etl-pipeline/1.0"
```

Turning `trust_env` off also stops Requests from reading `.netrc` and `REQUESTS_CA_BUNDLE`. If the job relies on either, leave it on and pass `proxies=` with each call.

Using a `Session` keeps connections alive, which reduces latency and TLS handshakes across paged API calls. If the source requires a fixed exit address for the whole run, a static residential endpoint such as those offered by [ProxyJam](https://proxyjam.com/isp-proxies/) is a natural fit. If the source is better accessed from many addresses, rotate per batch rather than per request, so pagination and `ETag` checks stay consistent.

Set explicit timeouts. The `requests` default timeout is `None`, which means a stalled proxy connection can hold a worker forever. Use a tuple such as `timeout=(5, 30)` for connect and read timeouts. For paginated endpoints, also cap total pages and total records so a looping cursor cannot run forever.

Handle throttling with bounded retries. Respect `Retry-After` when present, add jitter, and give up after a fixed number of attempts. Retrying a `401` or `403` rarely helps; refreshing an OAuth token might. If credentials are part of the proxy URL, construct that URL once in configuration and avoid logging it.

## Transform: keep it deterministic

Transformation should not need a proxy. It should be pure enough to test offline with fixture payloads. Typical steps include type normalization, deduplication, currency or timezone conversion, and dropping fields that should not be stored. Keep the raw payload in a staging area or object store when traceability matters. That lets you re-run the transform without calling the source again, which also reduces load on the remote site and on your egress endpoints.

Use standard library tools where they fit. `json` handles parsing, `decimal` avoids float rounding errors in money fields, and `zoneinfo` handles timezones. Validate records against a schema before loading, and quarantine invalid rows with an error reason instead of failing the entire run silently or dropping them without a trace.

## Load: idempotency and transactions

Loading is where partial failures become expensive. Use a transaction or an upsert keyed by a natural identifier and batch id. For a small pipeline, `sqlite3` with `INSERT ... ON CONFLICT DO UPDATE` is enough to demonstrate the pattern:

```python
def load(conn, rows):
    with conn:
        conn.executemany(
            """
            INSERT INTO items (id, source, payload, updated_at)
            VALUES (:id, :source, :payload, :updated_at)
            ON CONFLICT(id) DO UPDATE SET
              payload = excluded.payload,
              updated_at = excluded.updated_at
            """,
            rows,
        )
```

For larger systems, use the database's native bulk loader and stage into a temporary table before merging. If the load goes to a remote warehouse or SaaS API, that call may also need the proxy. Keep extract and load proxy settings separate, because the destination may be an internal service that should bypass the proxy via `NO_PROXY` or a direct client.

## Operations that keep pipelines trustworthy

Configuration should come from environment variables or a secrets manager. Validate required variables at startup so the run fails before touching any data. Record the proxy host and port, not the credentials, in run metadata.

Logging should be structured. One line per event with `run_id`, `stage`, `source`, `duration_ms`, and `status` makes a failed batch easy to trace. Use the `logging` module instead of print statements so levels and handlers can be configured per environment. Never log full request headers containing proxy `Proxy-Authorization` or target tokens.

Schedule with a tool you already operate, for example cron, a systemd timer, or a workflow runner. Make sure only one run per partition executes at a time, or use advisory locks. Add a health probe that checks connectivity through the proxy before a large batch starts, using a lightweight endpoint and a short timeout.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `requests.exceptions.ProxyError: ... Tunnel connection failed: 407 Proxy Authentication Required` | Rejected proxy credentials. | Stop the run and fix the configuration. |
| `requests.exceptions.ProxyError: ... [Errno 111] Connection refused` | Wrong port, or the proxy is down. | Check `ETL_PROXY_URL`. |
| `KeyError: 'ETL_PROXY_URL'` | The variable is not set. | Validate required variables at startup. |

## Testing and verification

Test the transform layer with unit tests and saved payloads. Test the extract layer with a mock server or recorded responses, including simulated `407`, `429`, and timeout cases. In staging, run the pipeline against a small slice and confirm the exit address observed by an IP echo endpoint matches the expected ProxyJam endpoint or range. Compare row counts between source and destination, and check for duplicate keys.

When a run fails, debug in this order: is the proxy reachable, did authentication succeed, did the source answer, and did the transform or load reject the data? Separating those questions saves time and keeps one failing stage from being misdiagnosed as another. Proxies are an infrastructure detail; the pipeline's correctness still depends on schema discipline, idempotent writes, and observable errors.
