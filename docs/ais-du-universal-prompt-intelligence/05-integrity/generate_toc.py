#!/usr/bin/env python3
"""Regenerate README.md's TOC from Markdown headings in this directory."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
readme = root / "README.md"
source = readme.read_text(encoding="utf-8")
start, end = "<!-- TOC:START -->", "<!-- TOC:END -->"
if start not in source or end not in source:
    raise SystemExit("TOC markers are missing")
items = []
for path in sorted(root.rglob("*.md")):
    if path == readme:
        continue
    rel = path.relative_to(root).as_posix()
    heading = next((line[2:].strip() for line in path.read_text(encoding="utf-8").splitlines() if line.startswith("# ")), path.stem)
    items.append(f"- [{heading}]({rel})")
block = start + "\n" + "\n".join(items) + "\n" + end
source = re.sub(re.escape(start) + r".*?" + re.escape(end), block, source, flags=re.S)
readme.write_text(source, encoding="utf-8")
print(f"Updated TOC with {len(items)} entries")
