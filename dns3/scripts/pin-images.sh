#!/usr/bin/env bash
# =============================================================================
# MCore Academy Lab — resolve and pin image digests in compose.yaml
# Replaces every `@sha256:PIN_*` placeholder with the real manifest digest.
# Idempotent: re-running after pinning is a no-op.
# =============================================================================
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
COMPOSE="compose.yaml"

command -v docker >/dev/null 2>&1 || { echo "ERROR: docker not found" >&2; exit 1; }
docker buildx version >/dev/null 2>&1 || { echo "ERROR: docker buildx not available" >&2; exit 1; }

declare -A IMAGES=(
  [PIN_UNBOUND_DIGEST]="mvance/unbound:1.22.0"
  [PIN_COREDNS_DIGEST]="coredns/coredns:1.12.1"
  [PIN_ADGUARD_DIGEST]="adguard/adguardhome:v0.107.65"
  [PIN_CLOUDFLARED_DIGEST]="cloudflare/cloudflared:2026.12.0"
)

rc=0
for token in "${!IMAGES[@]}"; do
  ref="${IMAGES[$token]}"
  if ! grep -q "@sha256:${token}" "$COMPOSE"; then
    echo "==> ${token}: already pinned, skipping"
    continue
  fi
  echo "==> resolving ${ref}"
  if ! digest="$(docker buildx imagetools inspect "$ref" --format '{{.Manifest.Digest}}' 2>/dev/null)"; then
    echo "    ERROR: cannot resolve ${ref} — verify the tag exists upstream" >&2
    rc=1
    continue
  fi
  case "$digest" in
    sha256:*) ;;
    *) echo "    ERROR: unexpected digest for ${ref}: ${digest}" >&2; rc=1; continue ;;
  esac
  sed -i "s|@sha256:${token}|@${digest}|g" "$COMPOSE"
  echo "    ${ref} -> @${digest}"
done

if [[ $rc -ne 0 ]]; then
  echo "One or more images could not be pinned. Fix the tags in this script and re-run." >&2
  exit $rc
fi

echo "==> all images pinned. Verify with: grep 'image:' ${COMPOSE}"
