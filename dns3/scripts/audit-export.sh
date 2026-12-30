#!/usr/bin/env bash
# =============================================================================
# MCore Academy Lab — audit / anomaly export
# Produces JSON, CSV and syslog artifacts from the AdGuard Home query log,
# plus a live resolution snapshot and a SHA-256 manifest of the export bundle.
#
# Usage: bash scripts/audit-export.sh [output_dir]
# =============================================================================
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
OUT="${1:-audit-export/$(date -u +%Y%m%dT%H%M%SZ)}"
mkdir -p "$OUT"

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }

command -v jq >/dev/null 2>&1 || { echo "ERROR: jq is required (apt install jq)" >&2; exit 1; }

# --- 1. AdGuard Home query log (raw JSON) ------------------------------------
log "exporting AdGuard Home query log"
docker exec mcore-adguard cat /opt/adguardhome/work/data/querylog.json \
  > "$OUT/querylog.json" 2>/dev/null || echo "[]" > "$OUT/querylog.json"

# --- 2. JSON -> CSV ----------------------------------------------------------
log "converting query log to CSV"
jq -r '
  ["time","client","question","type","answer","reason","elapsedMs","upstream"],
  (.data[]? | [
     (.T // ""),
     (.IP // ""),
     (.QH // ""),
     (.QT // ""),
     ((.Answer // "") | tostring),
     (.Reason // ""),
     ((.ElapsedMs // 0) | tostring),
     (.Upstream // "")
   ]) | @csv
' "$OUT/querylog.json" > "$OUT/querylog.csv"

# --- 3. anomaly summary (blocked + NXDOMAIN + SERVFAIL) ---------------------
log "building anomaly summary"
jq -r '
  [ .data[]? | select(.Reason != "NotFilteredNotFound" and .Reason != "NotFilteredWhiteList") ]
  | group_by(.Reason)
  | map({ reason: .[0].Reason, count: length })
' "$OUT/querylog.json" > "$OUT/anomaly-summary.json"

# --- 4. syslog emission ------------------------------------------------------
log "emitting syslog lines"
if command -v logger >/dev/null 2>&1; then
  jq -r '
    .data[]?
    | select(.Reason != "NotFilteredNotFound" and .Reason != "NotFilteredWhiteList")
    | "MCORE-DNS-AUDIT client=\(.IP) qname=\(.QH) qtype=\(.QT) reason=\(.Reason) upstream=\(.Upstream // "-")"
  ' "$OUT/querylog.json" | while IFS= read -r line; do
      logger -t mcore-dns -p daemon.notice -- "$line"
    done
  ok_syslog=1
else
  echo "    logger not available — skipping syslog emission"
  ok_syslog=0
fi

# --- 5. live resolution snapshot --------------------------------------------
log "capturing live resolution snapshot"
{
  echo "# MCore Academy Lab — resolution snapshot $(date -u +%FT%TZ)"
  for q in ns1.mcoredns.com.local dns3.mcoredns.com.local mcoredns.com doubleclick.net cloudflare.com; do
    echo "--- ${q}"
    if command -v dig >/dev/null 2>&1; then
      dig +noall +answer +comments @127.0.0.1 -p 53 "$q" A 2>&1 || true
    else
      echo "dig not installed"
    fi
  done
} > "$OUT/resolution-snapshot.txt"

# --- 6. manifest -------------------------------------------------------------
log "hashing export bundle"
( cd "$OUT" && sha256sum ./* > SHA256SUMS && cat SHA256SUMS )

log "export complete: ${OUT}"
echo "    files: querylog.json  querylog.csv  anomaly-summary.json  resolution-snapshot.txt  SHA256SUMS"
echo "    syslog: journalctl -t mcore-dns --since '1 hour ago'"
