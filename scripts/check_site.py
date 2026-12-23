#!/usr/bin/env python3
"""Check the built site (dist/) as a visitor sees it. Run after `npm run build`.

Fails on thin or empty pages, empty sections and table cells, missing or duplicate
titles, descriptions and H1, broken internal links, anchors and images, images without
alt text, pages missing from the sitemap, guides missing from their section page, and
leftover placeholder text.
"""
import collections
import pathlib
import re
import sys
from html.parser import HTMLParser
from urllib.parse import unquote, urljoin, urlsplit

ROOT = pathlib.Path(__file__).resolve().parents[1]
DIST = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "dist").resolve()
MIN_WORDS_GUIDE = 250   # own text, without navigation and page furniture
MIN_WORDS_INDEX = 40
VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
# Rendered around the article on every page, so not evidence that a page has content.
FURNITURE = {"agent-prompt", "guide-cta", "guide-meta", "consent", "pagination-links"}
PLACEHOLDER = re.compile(r"\b(lorem ipsum|TODO|TBD|FIXME|coming soon)\b|\[object Object\]|\{\{")


class Page(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.title, self.description, self.canonical = [], "", "", ""
        self.robots, self.ids, self.links, self.images = "", set(), [], []
        self.h1, self.words, self.text = [], 0, []
        self.sections, self.cells, self.list_links = [], [], []

    def handle_starttag(self, tag, attrs):
        a = {k: v or "" for k, v in attrs}
        if a.get("id"):
            self.ids.add(a["id"])
        if tag == "meta" and a.get("name") == "description":
            self.description = a.get("content", "").strip()
        if tag == "meta" and a.get("name") == "robots":
            self.robots = a.get("content", "")
        if tag == "link" and a.get("rel") == "canonical":
            self.canonical = a.get("href", "")
        if tag == "a" and "href" in a:
            self.links.append(a["href"])
            if self.within("guide-list"):
                self.list_links.append(a["href"])
        if tag == "img":
            self.images.append((a.get("src", ""), a.get("alt"), self.within("sl-markdown-content")))
            if self.sections and self.own():
                self.sections[-1][2] += 1
        if tag == "h1":
            self.h1.append("")
        if tag in ("h2", "h3", "h4") and self.own():
            self.sections.append([int(tag[1]), "", 0])
        if tag in ("td", "th") and self.own():
            self.cells.append([tag, ""])
        if tag not in VOID:
            self.stack.append((tag, set(a.get("class", "").split())))

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)
        if tag not in VOID:
            self.handle_endtag(tag)

    def handle_endtag(self, tag):
        for i in range(len(self.stack) - 1, -1, -1):
            if self.stack[i][0] == tag:
                del self.stack[i:]
                break

    def within(self, cls):
        return any(cls in c for _, c in self.stack)

    def own(self):
        return self.within("sl-markdown-content") and not any(c & FURNITURE for _, c in self.stack)

    def handle_data(self, data):
        tags = {t for t, _ in self.stack}
        if "title" in tags and "head" in tags:
            self.title += data
        if tags & {"script", "style"}:
            return
        if "h1" in tags and self.h1:
            self.h1[-1] += data
        if not self.own():
            return
        words = len(data.split())
        self.words += words
        if not tags & {"code", "pre"}:
            self.text.append(data)
        if self.sections:
            if tags & {"h2", "h3", "h4"}:
                self.sections[-1][1] += data
            else:
                self.sections[-1][2] += words
        if self.cells and tags & {"td", "th"}:
            self.cells[-1][1] += data


pages, errors = {}, []
for file in DIST.rglob("*.html"):
    path = "/" + str(file.relative_to(DIST)).removesuffix("index.html")
    page = Page()
    page.feed(file.read_text(encoding="utf-8"))
    pages[path] = page
if len(pages) < 2:
    sys.exit(f"no built pages in {DIST}")

site = urlsplit(pages["/"].canonical)
base = site.path.rstrip("/")
sitemap = "".join(f.read_text() for f in DIST.glob("sitemap-[0-9]*.xml"))
content = {p: v for p, v in pages.items() if p != "/404.html"}

for path, page in sorted(content.items()):
    def bad(message):
        errors.append(f"{path}: {message}")

    parts = [x for x in path.split("/") if x]
    is_article = len(parts) == 3 or (len(parts) == 2 and parts[0] == "compare")
    minimum = MIN_WORDS_GUIDE if is_article else MIN_WORDS_INDEX
    if page.words < minimum:
        bad(f"thin page, {page.words} words of its own (minimum {minimum})")
    if not page.title.strip():
        bad("no title")
    if not 50 <= len(page.description) <= 200:
        bad(f"description length {len(page.description)}, expected 50 to 200")
    if len(page.h1) != 1 or not page.h1[0].strip():
        bad(f"expected one H1, found {len(page.h1)}")
    if "noindex" in page.robots:
        bad("noindex")
    if page.canonical != f"{site.scheme}://{site.netloc}{base}{path}":
        bad(f"canonical is {page.canonical}")
    if f"<loc>{page.canonical}</loc>" not in sitemap:
        bad("missing from the sitemap")
    for i, (level, name, words) in enumerate(page.sections):
        has_child = i + 1 < len(page.sections) and page.sections[i + 1][0] > level
        if not words and not has_child:
            bad(f"empty section: {name.strip()}")
    if any(tag == "td" and not text.strip() for tag, text in page.cells):
        bad("empty table cell")
    if match := PLACEHOLDER.search(" ".join(page.text)):
        bad(f"placeholder text: {match.group(0)}")
    for src, alt, in_article in page.images:
        if in_article and not (alt or "").strip():
            bad(f"image without alt: {src}")
    for target in set(page.links) | {src for src, _, _ in page.images}:
        url = urlsplit(urljoin(f"{site.scheme}://{site.netloc}{base}{path}", target))
        if url.netloc != site.netloc or url.scheme not in ("http", "https"):
            continue
        local = unquote(url.path).removeprefix(base) or "/"
        if local in pages:
            if url.fragment and unquote(url.fragment) not in pages[local].ids:
                bad(f"broken anchor: {target}")
        elif not (DIST / local.lstrip("/")).is_file():
            bad(f"broken link: {target}")
    if len(parts) == 2 and parts[0] == "proxy-setup":
        listed = {urlsplit(x).path.removeprefix(base) for x in page.list_links}
        for guide in (p for p in content if p.startswith(path) and p != path):
            if guide not in listed:
                bad(f"section page does not list {guide}")

for field in ("title", "description"):
    seen = collections.defaultdict(list)
    for path, page in content.items():
        seen[getattr(page, field).strip()].append(path)
    errors += [f"duplicate {field}: {', '.join(sorted(p))}" for p in seen.values() if len(p) > 1]

if errors:
    print("\n".join(errors))
    sys.exit(f"{len(errors)} problems on {len(content)} pages")
print(f"ok: {len(content)} pages have content, metadata, working links and images")
