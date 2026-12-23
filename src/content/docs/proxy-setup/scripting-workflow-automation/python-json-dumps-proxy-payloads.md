---
title: "Python json.dumps for Proxy Configs and Logs"
description: "Learn json.dumps options, handle non-serializable values, send JSON through a proxy, and redact proxy credentials before logging."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/python-json-dumps-proxy-payloads"
primary_keyword: "python json dumps"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://docs.python.org/3/library/json.html"
  - "https://requests.readthedocs.io/en/latest/user/quickstart/#more-complicated-post-requests"
  - "https://docs.python.org/3/library/dataclasses.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=python-json-dumps-proxy-payloads"
related:
  - "embedding-proxy-in-application-code"
  - "python-etl-pipeline-proxy"
  - "check-python-syntax-before-running"
---

Python's `json` module converts between Python objects and JSON text. `json.dumps()` serializes a Python object to a string, while `json.dump()` writes it directly to a file-like object. The functions look simple, but they have enough options and edge cases to matter in production, especially when the JSON contains request payloads, configuration, or proxy credentials that must not leak into logs.

Tested on 2026-12-23: the examples on Python 3.14.11 with requests 2.34.2 (python:3.14.11-slim), the POST sent to a local test server, against a local authenticated test proxy.

## Basic behavior and useful options

The default call produces compact, ASCII-escaped JSON:

```python
import json

payload = {"url": "https://example.com", "retries": 3, "tags": ["a", "b"]}
text = json.dumps(payload)
```

Useful keyword arguments include:

- `indent`: pretty-prints with a given number of spaces or a prefix string. Good for configuration files, wasteful for network payloads.
- `separators`: controls item and key separators. `separators=(",", ":")` removes spaces for smaller output.
- `sort_keys`: sorts keys alphabetically. Helpful for deterministic file output and diffing.
- `ensure_ascii`: when `True` (the default), non-ASCII characters are escaped as `\uXXXX`. Set it to `False` to keep UTF-8 characters readable, then encode the result as UTF-8 when writing bytes.
- `default`: a function called for objects the encoder cannot serialize. This is the standard way to support types such as `datetime`, `Decimal`, or `Path`.
- `allow_nan`: Python accepts `NaN` and `Infinity` by default, which are not valid strict JSON. Set it to `False` to raise an error instead.

```python
from datetime import date
from decimal import Decimal
import json

def to_jsonable(obj):
    if isinstance(obj, Decimal):
        return str(obj)
    if isinstance(obj, date):
        return obj.isoformat()
    raise TypeError(f"Object of type {type(obj).__name__} is not JSON serializable")

print(json.dumps({"day": date(2026, 12, 16), "amount": Decimal("10.50")}, default=to_jsonable))
```

Encoding a `Decimal` as a string avoids binary floating-point surprises at the receiver, provided the receiver expects a string. Some APIs prefer numbers, so check the contract.

## json.dumps versus requests' json parameter

When sending JSON with `requests`, the `json=` parameter serializes the object internally and sets `Content-Type: application/json`:

```python
import requests

r = requests.post(
    "https://api.example.com/items",
    json={"name": "widget", "count": 2},
    proxies={"https": "http://user:pass@proxy.example.com:8080"},
    timeout=20,
)
```

This is usually safer than calling `json.dumps` yourself, passing the string as `data=`, and forgetting the content type header. Use explicit `json.dumps` when you need the string for signing, hashing, storing in a queue, or sending through a client library that only accepts a body string. If you need non-default serialization, use `data=json.dumps(payload, default=...)` with `headers={"Content-Type": "application/json"}`.

## Serializing proxy configuration safely

Proxy settings are commonly stored in JSON files or environment variables. Credentials in a proxy URL are a redaction problem waiting to happen. When logging a configuration object or returning it from an API, replace the password before calling `json.dumps`:

```python
import json
from urllib.parse import urlsplit, urlunsplit

def redact_proxy(url: str) -> str:
    parts = urlsplit(url)
    if parts.password is None:
        return url
    host = parts.hostname or ""
    if parts.port:
        host = f"{host}:{parts.port}"
    netloc = f"{parts.username}:***@{host}" if parts.username else host
    return urlunsplit((parts.scheme, netloc, parts.path, parts.query, parts.fragment))

config = {"proxy": "http://user:s3cret@proxy.example.com:8080"}
print(json.dumps({"proxy": redact_proxy(config["proxy"])}))
```

The original value stays in the runtime configuration; only the logged copy is redacted. Do not rely on string replacement like `replace("s3cret", "***")`, which can miss URL-encoded forms. Parsing the URL handles percent-encoding and missing components more predictably.

JSON logs deserve the same care. A structured logging formatter that dumps request context can accidentally include the full `proxies` dictionary, an `Authorization` header, or cookies. Define an allowlist of fields to log, and add a test that asserts credentials do not appear in emitted log lines.

## Handling common errors

`TypeError: Object of type X is not JSON serializable` is the most frequent failure. It means the object graph contains something the encoder does not know. Provide a `default` function that explicitly converts known types and raises for unknown ones, rather than using `default=str` globally. Global `str()` conversion hides bugs and can silently serialize passwords, objects, or memory addresses.

`json.JSONDecodeError` on reading config files usually points to a trailing comma, single quotes, or comments, none of which strict JSON allows. When loading untrusted JSON, validate the result with a schema or explicit type checks; a successful parse only proves the text was well formed.

Round-trip tests are cheap and catch surprises with dates, decimals, and Unicode. Serialize, deserialize, and compare the result with the expected structure. For templates or signed payloads, use `sort_keys=True` and stable separators so the byte output is reproducible.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `TypeError: Object of type set is not JSON serializable` | The encoder does not know the type (here a `set`). | Pass a `default` function that converts known types. |

## A note on proxies and JSON APIs

JSON APIs accessed through a proxy behave the same as any HTTPS request: the tunnel carries TLS, and the proxy sees the destination hostname and port but not the JSON body. If a request fails with `407`, the proxy rejected authentication before the JSON was delivered. If the target returns `415 Unsupported Media Type`, check that `Content-Type` matches the body. Using a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=python-json-dumps-proxy-payloads) for a stable integration keeps the network path consistent while the serialization and validation logic stays independent of the proxy layer.
