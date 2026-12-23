#!/usr/bin/env python3
"""Write each fenced code block of each guide to <out>/<guide>/<lang>-<n>.txt (n counts per language)."""
import collections
import pathlib
import re
import sys

docs, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
fence = re.compile(r"^([ \t]*)```(\w*)[^\n]*\n(.*?)^\1```[ \t]*$", re.M | re.S)
for guide in sorted(docs.glob("*/*.md")):
    seen = collections.Counter()
    for indent, lang, body in fence.findall(guide.read_text(encoding="utf-8")):
        lang = lang or "text"
        seen[lang] += 1
        target = out / guide.stem / f"{lang}-{seen[lang]}.txt"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("".join(line.removeprefix(indent) for line in body.splitlines(True)), encoding="utf-8")
