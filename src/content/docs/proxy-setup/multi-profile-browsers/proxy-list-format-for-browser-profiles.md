---
title: "Proxy List Formats for Browser Profile Importers"
description: "Compare proxy list formats, delimiters, and credential fields. Convert and validate lists before importing them into browser profiles."
section: "multi-profile-browsers"
slug: "proxy-setup/multi-profile-browsers/proxy-list-format-for-browser-profiles"
primary_keyword: "proxy list format browser profile"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://curl.se/docs/manpage.html"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxy-list-format-for-browser-profiles"
related:
  - "import-proxy-list-into-browser-profiles"
  - "proxy-authentication-types-browser-profiles"
  - "proxy-rotation-rules-browser-profiles"
  - "bulk-assign-proxies-multiple-browser-profiles"
  - "add-proxy-to-isolated-browser-profile"
---

Use a CSV with separate `protocol`, `host`, `port`, `username`, and `password` columns whenever the importer allows it. If it takes one line per proxy, follow its documented order and percent-encode credentials in URL-style strings.

Proxy providers and multi-profile browsers rarely agree on a single line format. One dashboard exports `host:port:user:pass`, another gives `user:pass@host:port`, and a browser importer may want a CSV with named columns. When the format is wrong, the import either fails loudly or, worse, succeeds with shifted fields. This guide explains the formats you are likely to see, how to convert between them, and how to validate the result before assigning endpoints to profiles.

## Formats you will encounter

There are five common shapes. Each can carry the same information, but the delimiter and field order change how a parser reads it.

| Format | Example | Common source |
|---|---|---|
| `protocol://user:pass@host:port` | `socks5://alice:secret@proxy.example.com:1080` | Connection string style |
| `host:port:user:pass` | `proxy.example.com:8080:alice:secret` | Provider bulk export |
| `host:port` | `proxy.example.com:8080` | IP-allowlisted endpoints |
| `user:pass@host:port` | `alice:secret@proxy.example.com:8080` | Dashboard display or short export |
| `protocol://host:port` | `http://proxy.example.com:8080` | Endpoint lists without auth |

Some tools also support semicolon or tab separated values, or a four-column CSV. Check the importer dialog for the exact expected order. If it offers a labeled column mapping, use it so field order stops mattering.

## Delimiters and parsing pitfalls

Colon-delimited formats are fragile when a password contains a colon. `host:port:user:pa:ss` has five pieces, and a naive parser that splits on every colon will see the password as truncated. The same risk applies to commas in CSV files and to `@` signs in credentials when using the URL style.

The practical fixes are:

- **If credentials contain the delimiter, use CSV with quoted fields.** CSV parsers understand that commas inside quotes are data, and most similarly handle quoted fields with other delimiters.
- **Percent-encode credentials in URL-style strings.** RFC 3986 encoding turns `@`, `:`, `/`, `?`, and `#` into safe sequences. A password `p@ss:word` becomes `p%40ss%3Aword`, making the string unambiguous to parse.
- **Keep host and port in separate columns** whenever the importer allows it. Structured columns remove most ambiguity.

Other characters that cause trouble:

- **Whitespace and line endings.** Windows exports use CRLF. A parser that keeps the carriage return appended to the last column produces a password with an invisible character. Convert to LF and trim each field.
- **BOM and non-ASCII punctuation.** UTF-8 files exported from some spreadsheet tools start with a byte order mark, which can attach itself to the first header or host. Save as plain UTF-8 without BOM.
- **IPv6 literals.** If a host is an IPv6 address, wrap it in brackets in URL-style strings: `http://user:pass@[2001:db8::1]:8080`. In column format, the host goes in the host column without brackets.
- **Missing protocol.** A bare `host:port` does not say whether the gateway speaks HTTP or SOCKS5. Ask your provider or keep a separate protocol column.

## Validate the list before importing

Before loading anything into a browser profile, parse the file with the same logic you expect the importer to use. A simple Python check catches most problems.

```python
import csv
from urllib.parse import urlsplit

# Example: validate protocol://user:pass@host:port lines
allowed_schemes = {"http", "https", "socks5", "socks5h"}

with open("proxies.txt", encoding="utf-8") as f:
    lines = [line.strip() for line in f if line.strip()]

for i, line in enumerate(lines, 1):
    try:
        parsed = urlsplit(line)
        port = parsed.port
        valid = parsed.scheme in allowed_schemes and parsed.hostname and port is not None
    except ValueError:
        valid = False
        port = None
    if not valid:
        print(f"line {i}: could not parse: {line}")
        continue
    if not 1 <= port <= 65535:
        print(f"line {i}: bad port {port}")
```

For CSV input, open with `csv.DictReader`, verify that every required column exists, check that ports are integers in the valid range, and count duplicates by host and port. If a password was percent-encoded for a URL but you are putting it into a separate password field, decode it with `unquote` first. Otherwise the literal `%40` becomes the password and authentication fails.

## Converting between common shapes

A short script can normalize a provider export into CSV for a browser importer.

```python
import csv

rows = []
with open("provider-export.txt", encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        host, port, user, password = line.split(":", 3)
        rows.append({
            "profile_name": "",
            "protocol": "http",
            "host": host,
            "port": port,
            "username": user,
            "password": password,
        })

with open("browser-import.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(f, fieldnames=["profile_name", "protocol", "host", "port", "username", "password"])
    writer.writeheader()
    writer.writerows(rows)
```

Note the `split(":", 3)` which limits the split to three delimiters so that a password containing colons survives intact. Also note that `protocol` is hardcoded to `http` above; change it to match what the provider issued for that export. Never assume a port implies a protocol, because gateways often expose HTTP and SOCKS5 on different ports and sometimes remap them.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| The password is cut short | It contains a colon and the parser split on every colon | Limit the split to the first three colons or use quoted CSV |
| The last field fails although it looks correct | A Windows carriage return stayed attached to it | Convert line endings to LF and trim each value |
| Only the first row or header is not recognized | A byte order mark precedes the first character | Save as UTF-8 without BOM |
| A password containing `%40` or `%3A` is rejected | A percent-encoded value was put into a plain password field | Decode it before writing the column |
| An IPv6 host breaks the line into wrong parts | The address has no brackets in a URL-style string | Wrap it in square brackets, or use a separate host column |

## After import

Check a sample row in the profile editor. The host field should contain only the hostname or IP, the port should be numeric, and the username and password fields should be populated exactly as issued. Launch one profile and query an IP echo page to confirm the endpoint is reachable and authenticating.

If you are using static residential endpoints from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxy-list-format-for-browser-profiles), the dashboard shows the host, port, and credentials for each endpoint. Copy them into your structured source file once, then generate import files from that source rather than pasting from the dashboard repeatedly. That keeps your input clean and makes it easy to regenerate after adding endpoints from the [pricing page](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxy-list-format-for-browser-profiles).

## Quick checklist

- The format matches the importer: connection string, CSV columns, or `host:port:user:pass`.
- Credentials with delimiters are quoted in CSV or percent-encoded in URLs.
- File uses UTF-8 without BOM and LF line endings.
- Protocol is stored explicitly, not guessed from the port.
- A parsed preview shows the expected host, port, username, and password for every row.