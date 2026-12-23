#!/usr/bin/env python3
"""Open or update one GitHub issue listing guides not reviewed for more than 90 days."""
import argparse
import datetime
import json
import os
import pathlib
import re
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
DOCS = ROOT / "src" / "content" / "docs" / "proxy-setup"
MAX_AGE_DAYS = 90
MARKER = "<!-- guide-review -->"
TITLE = "Guide review: pages not reviewed in 90 days"


def stale_guides(today):
    stale = []
    for path in sorted(DOCS.glob("*/*.md")):
        if path.name == "index.md":
            continue
        match = re.search(r'^last_reviewed:\s*["\']?(\d{4}-\d{2}-\d{2})', path.read_text(encoding="utf-8"), re.M)
        reviewed = datetime.date.fromisoformat(match.group(1)) if match else None
        if reviewed is None or (today - reviewed).days > MAX_AGE_DAYS:
            stale.append((str(reviewed or "never"), path.relative_to(ROOT).as_posix()))
    return sorted(stale)


def api(method, url, data=None):
    request = urllib.request.Request(
        url,
        json.dumps(data).encode() if data else None,
        {
            "Accept": "application/vnd.github+json",
            "Authorization": f"Bearer {os.environ['GITHUB_TOKEN']}",
            "X-GitHub-Api-Version": "2022-11-28",
        },
        method=method,
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true", help="print the issue body, call nothing")
    parser.add_argument("--today", type=datetime.date.fromisoformat, default=datetime.date.today())
    args = parser.parse_args()

    stale = stale_guides(args.today)
    repo = os.environ.get("GITHUB_REPOSITORY", "getproxyjam/proxy-setup-guides")
    lines = [f"- [ ] `{reviewed}` [{path}](https://github.com/{repo}/blob/main/{path})" for reviewed, path in stale]
    summary = f"{len(stale)} guides have `last_reviewed` older than {MAX_AGE_DAYS} days (checked {args.today})."
    body = "\n".join([MARKER, summary, "", *lines])
    if args.dry_run:
        print(body)
        return

    issues = f"{os.environ.get('GITHUB_API_URL', 'https://api.github.com')}/repos/{repo}/issues"
    open_issues = api("GET", f"{issues}?state=open&creator=github-actions%5Bbot%5D&per_page=100")
    existing = next((issue for issue in open_issues if MARKER in (issue.get("body") or "")), None)
    if existing:
        api("PATCH", f"{issues}/{existing['number']}", {"body": body})
        print(f"updated issue #{existing['number']}: {len(stale)} stale")
    elif stale:
        print(f"opened issue #{api('POST', issues, {'title': TITLE, 'body': body})['number']}: {len(stale)} stale")
    else:
        print("nothing to review")


if __name__ == "__main__":
    main()
