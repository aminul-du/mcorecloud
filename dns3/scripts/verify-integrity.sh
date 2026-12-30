#!/usr/bin/env bash
# =============================================================================
# MCore Academy Lab — SHA-256 integrity manifest for all generated config
# Usage:
#   bash scripts/verify-integrity.sh --write   # (re)generate SHA256SUMS
#   bash scripts/verify-integrity.sh           # verify against SHA256SUMS
# =============================================================================
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
MANIFEST="SHA256SUMS"

# Every file that constitutes the deployed configuration surface.
TARGETS=(
  compose.yaml
  .env.example
  coredns/Corefile
  coredns/zones/mcoredns.com.local.zone
  coredns/zones/mcoredns.com.zone
  unbound/unbound.conf
  adguardhome/AdGuardHome.yaml
  cloudflared/config.yml
  scripts/bootstrap.sh
  scripts/pin-images.sh
  scripts/selftest.sh
  scripts/audit-export.sh
  scripts/verify-integrity.sh
  systemd/mcore-dns-stack.service
)

if [[ "${1:-}" == "--write" ]]; then
  : > "$MANIFEST"
  for f in "${TARGETS[@]}"; do
    [[ -f "$f" ]] || { echo "WARN: missing $f" >&2; continue; }
    sha256sum "$f" >> "$MANIFEST"
  done
  echo "==> wrote ${MANIFEST} ($(wc -l < "$MANIFEST") entries)"
  cat "$MANIFEST"
  exit 0
fi

[[ -f "$MANIFEST" ]] || { echo "ERROR: ${MANIFEST} not found. Run with --write first." >&2; exit 1; }
sha256sum --check --strict "$MANIFEST"
echo "==> integrity OK: all $(wc -l < "$MANIFEST") files match ${MANIFEST}"
