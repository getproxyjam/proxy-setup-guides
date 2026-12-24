#!/usr/bin/env python3
"""Validate guide metadata, internal references, and repository boundaries."""
import pathlib
import posixpath
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
DOCS = ROOT / "src" / "content" / "docs" / "proxy-setup"
COMPARE = ROOT / "src" / "content" / "docs" / "compare"
SECTIONS = {
    "proxy-routing-tunneling", "scripting-workflow-automation",
    "scraping-data-extraction", "traffic-inspection-debugging",
    "desktop-mobile-setup", "messaging-apps", "browsers-extensions",
    "multi-profile-browsers", "campaign-tracking-tools",
}
articles = sorted(p for p in DOCS.glob("*/*.md") if p.name != "index.md")
slugs = {p.stem for p in articles}
routes = {
    re.search(r'^slug:\s*["\']?([^"\'\n]+)', p.read_text(encoding="utf-8"), re.M).group(1): p
    for p in articles
    if re.search(r'^slug:\s*["\']?([^"\'\n]+)', p.read_text(encoding="utf-8"), re.M)
}
errors = []


def route_of(path):
    """Built route of a comparison page: its slug, else its file path."""
    match = re.search(r'^slug:\s*["\']?([^"\'\n]+)', path.read_text(encoding="utf-8"), re.M)
    if match:
        return match.group(1).strip("/")
    name = "compare/" + path.relative_to(COMPARE).with_suffix("").as_posix()
    return name.removesuffix("/index")


comparisons = sorted([*COMPARE.rglob("*.md"), *COMPARE.rglob("*.mdx")])
linkable = slugs | {p.stem for p in comparisons if p.stem != "index"}  # a guide may relate to a comparison
routes.update({route_of(p): p for p in comparisons})
if len(slugs) != len(articles):
    errors.append("duplicate guide filename slug")

if len(articles) != 113:
    errors.append(f"expected 113 guides, found {len(articles)}")

for path in articles:
    text = path.read_text(encoding="utf-8")
    rel = path.relative_to(ROOT)
    if "\u2014" in text or "\u2013" in text:
        errors.append(f"long dash: {rel}")
    if path.parent.name not in SECTIONS:
        errors.append(f"bad section directory: {rel}")
    if not text.startswith("---\n") or "\n---\n" not in text[4:]:
        errors.append(f"missing frontmatter: {rel}")
        continue
    frontmatter = text.split("\n---\n", 1)[0]
    for key in ("title", "description", "section", "slug", "primary_keyword", "search_intent", "sources", "related"):
        if not re.search(rf"^{key}:\s*", frontmatter, re.M):
            errors.append(f"missing frontmatter field {key}: {rel}")
    section = path.parent.name
    if not re.search(rf'^slug:\s*["\']?proxy-setup/{re.escape(section)}/{re.escape(path.stem)}["\']?\s*$', frontmatter, re.M):
        errors.append(f"slug does not match nested route: {rel}")
    if re.search(r"^sources:\s*\[\]\s*$", frontmatter, re.M):
        errors.append(f"empty sources: {rel}")
    related_block = frontmatter.split("related:", 1)[-1]
    related_slugs = re.findall(r'^\s*-\s*["\']?([a-z0-9-]+)["\']?\s*$', related_block, re.M)
    if len(related_slugs) != len(set(related_slugs)):
        errors.append(f"duplicate related guide: {rel}")
    for slug in related_slugs:
        if slug not in linkable:
            errors.append(f"unknown related guide {slug}: {rel}")
    for target in re.findall(r"\]\(([^)]+)\)", text):
        target = target.strip().split("#", 1)[0]
        if not target or target.startswith(("https://", "http://", "mailto:", "#")):
            continue
        if target.startswith("/"):
            errors.append(f"absolute internal link {target}: {rel}")
        elif not (path.parent / target).resolve().exists() and posixpath.normpath(
            re.search(r'^slug:\s*["\']?([^"\'\n]+)', frontmatter, re.M).group(1) + "/" + target
        ).rstrip("/") not in routes:
            errors.append(f"broken relative link {target}: {rel}")

section_routes = {f"proxy-setup/{s}" for s in SECTIONS if (DOCS / s / "index.md").exists()}
for path in comparisons:
    text = path.read_text(encoding="utf-8")
    rel = path.relative_to(ROOT)
    if "\u2014" in text or "\u2013" in text:
        errors.append(f"long dash: {rel}")
    if not text.startswith("---\n") or "\n---\n" not in text[4:]:
        errors.append(f"missing frontmatter: {rel}")
        continue
    frontmatter = text.split("\n---\n", 1)[0]
    for key in ("title", "description", "sources", "related"):
        if not re.search(rf"^{key}:", frontmatter, re.M):
            errors.append(f"missing frontmatter field {key}: {rel}")
    if re.search(r"^section:", frontmatter, re.M):
        errors.append(f"comparison page must not set section: {rel}")
    for slug in re.findall(r'^\s*-\s*["\']?([a-z0-9-]+)["\']?\s*$', frontmatter.split("related:", 1)[-1], re.M):
        if slug not in slugs:
            errors.append(f"unknown related guide {slug}: {rel}")
    prose = re.sub(r"```.*?```|~~~.*?~~~|`[^`\n]*`", "", text, flags=re.S)
    for target in re.findall(r"\]\(([^)]+)\)", prose):
        target = target.strip().split("#", 1)[0]
        if not target or target.startswith(("https://", "http://", "mailto:")):
            continue
        if target.startswith("/"):
            errors.append(f"absolute internal link {target}: {rel}")
            continue
        resolved = posixpath.normpath(f"{route_of(path)}/{target}")
        if not (path.parent / target).is_file() and resolved not in routes and resolved not in section_routes:
            errors.append(f"broken relative link {target}: {rel}")

for path in [*articles, *comparisons, *sorted((ROOT / "src" / "content").rglob("index.md")), *sorted((ROOT / "src" / "components").glob("*.astro"))]:
    if "utm_" in path.read_text(encoding="utf-8"):
        errors.append(f"UTM on an internal link (it overwrites the visitor's source in GA): {path.relative_to(ROOT)}")

for path in ROOT.rglob("*"):
    if path.is_file() and path.name == "opencode.json":
        errors.append(f"workspace MCP config present: {path.relative_to(ROOT)}")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print(f"ok: {len(articles)} guides, {len(comparisons)} comparisons, metadata and internal links valid")
