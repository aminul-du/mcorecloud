#!/usr/bin/env python3
"""Verify SHA256SUMS from this library root."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
manifest = root / "SHA256SUMS"
if not manifest.exists():
    raise SystemExit("SHA256SUMS not found")
failed = False
for line in manifest.read_text(encoding="utf-8").splitlines():
    if not line.strip():
        continue
    expected, rel = line.split("  ", 1)
    path = root / rel
    if not path.is_file():
        print(f"MISSING {rel}")
        failed = True
        continue
    import hashlib
    actual = hashlib.sha256(path.read_bytes()).hexdigest()
    if actual != expected:
        print(f"MISMATCH {rel}")
        failed = True
    else:
        print(f"OK {rel}")
raise SystemExit(1 if failed else 0)
