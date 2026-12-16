#!/usr/bin/env python3
"""Minimal repository checks; extend as content grows."""
import csv, pathlib, re, sys
ROOT = pathlib.Path(__file__).resolve().parents[1]
SECTIONS = {"proxy-routing-tunneling","scripting-workflow-automation","scraping-data-extraction","traffic-inspection-debugging","desktop-mobile-setup","messaging-apps","browsers-extensions","multi-profile-browsers","campaign-tracking-tools"}
errors = []
for p in (ROOT / "src" / "content" / "docs" / "proxy-setup").glob("*/*.md"):
    text = p.read_text(encoding="utf-8")
    if p.stem != "_index":
        if "\u2014" in text or "\u2013" in text: errors.append(f"long dash: {p}")
        if p.parent.name not in SECTIONS: errors.append(f"bad section dir: {p}")
for p in ROOT.rglob("*"):
    if p.is_file() and "opencode.json" in p.name: errors.append(f"workspace config present: {p}")
if errors:
    print("\n".join(errors)); sys.exit(1)
print("ok")
