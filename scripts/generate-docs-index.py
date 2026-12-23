#!/usr/bin/env python3
"""Deterministically generate docs/INDEX.md from Markdown files."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
OUT = DOCS / "INDEX.md"
EXCLUDED = {OUT.resolve()}

def title(path):
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("# "):
            return line[2:].strip()
    return path.stem.replace("-", " ").title()

def main():
    files = sorted(p for p in DOCS.rglob("*.md") if p.resolve() not in EXCLUDED)
    groups = {}
    for p in files:
        rel = p.relative_to(DOCS)
        group = rel.parts[0] if len(rel.parts) > 1 else "General"
        groups.setdefault(group, []).append(p)
    labels = {"architecture":"Architecture", "integrations":"Integrations", "deployment":"Deployment and operations", "development":"Development and governance", "General":"General documentation"}
    lines = ["# MCore Cloud Documentation Index", "", "> Generated from Markdown files under docs/. Do not hand-edit.", "> Regenerate with `python3 scripts/generate-docs-index.py`.", "", "## Start here", "", "- [Repository README](../README.md)", "- [Agent rules](../AGENTS.md)", "- [Local quickstart](LOCAL-QUICKSTART.md)", ""]
    for key in sorted(groups, key=lambda x: (x != "architecture", x.lower())):
        lines += [f"## {labels.get(key, key.replace('-', ' ').title())}", ""]
        for p in groups[key]:
            rel = p.relative_to(DOCS).as_posix()
            lines.append(f"- [{title(p)}]({rel})")
        lines.append("")
    lines += ["## External references", "", "- [Google Gemini Live API examples](https://github.com/google-gemini/gemini-live-api-examples)", "- [Live Interactions](https://aistudio.google.com/docs/live-api/live-interactions)", "- [Gemini Live API guide](https://ai.google.dev/gemini-api/docs/live-guide)", "- [Gemini Live tools](https://ai.google.dev/gemini-api/docs/live-tools)", "- [Google ADK streaming](https://google.github.io/adk-docs/streaming/)", "", "## Maintenance", "", "CI regenerates this index and verifies that the committed output is current.", ""]
    OUT.write_text("\n".join(lines), encoding="utf-8")

if __name__ == "__main__":
    main()
