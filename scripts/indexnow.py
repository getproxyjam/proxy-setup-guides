#!/usr/bin/env python3
"""Submit every URL of the deployed sitemap to IndexNow. Standard library only."""
import argparse
import json
import pathlib
import re
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

PUBLIC = pathlib.Path(__file__).resolve().parents[1] / "public"
ENDPOINT = "https://api.indexnow.org/indexnow"
LOC = "{http://www.sitemaps.org/schemas/sitemap/0.9}loc"


def find_key():
    for path in PUBLIC.glob("*.txt"):
        if re.fullmatch(r"[0-9a-f]{32}", path.stem) and path.read_text().strip() == path.stem:
            return path.stem
    raise SystemExit("no IndexNow key file in public/")


def fetch(url, attempts=5):
    for attempt in range(1, attempts + 1):
        try:
            with urllib.request.urlopen(url, timeout=30) as response:
                return response.read()
        except OSError:
            if attempt == attempts:
                raise
            time.sleep(10 * attempt)  # a fresh deploy can take a moment to be served


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--site", required=True, help="deployed site URL, including the base path")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    site = re.sub(r"^http://", "https://", args.site.rstrip("/") + "/")
    key = find_key()
    key_location = f"{site}{key}.txt"
    if fetch(key_location).decode().strip() != key:
        raise SystemExit(f"key file at {key_location} does not match")

    urls = []
    for child in ET.fromstring(fetch(site + "sitemap-index.xml")).iter(LOC):
        urls += [loc.text for loc in ET.fromstring(fetch(child.text)).iter(LOC)]
    urls = [url for url in urls if url.startswith(site)]
    if not urls:
        raise SystemExit(f"no sitemap URLs under {site}")
    print(f"{len(urls)} URLs, key {key_location}")
    if args.dry_run:
        return

    for start in range(0, len(urls), 10000):
        body = {
            "host": urllib.parse.urlsplit(site).netloc,
            "key": key,
            "keyLocation": key_location,
            "urlList": urls[start : start + 10000],
        }
        request = urllib.request.Request(
            ENDPOINT, json.dumps(body).encode(), {"Content-Type": "application/json; charset=utf-8"}
        )
        with urllib.request.urlopen(request, timeout=60) as response:
            print(f"IndexNow: HTTP {response.status}")


if __name__ == "__main__":
    main()
