#!/usr/bin/env bash
# =============================================================================
# MCore Academy Lab — Private DNS stack bootstrap
# Run once on the Debian 13.8 (Trixie) host, as root, from the repo root.
# =============================================================================
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
REPO_ROOT="$(pwd)"

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

# --- 1. preflight ------------------------------------------------------------
log "preflight: docker / compose v2"
command -v docker >/dev/null 2>&1 || die "docker not installed"
docker compose version >/dev/null 2>&1 || die "docker compose v2 plugin not available"
[[ "$(id -u)" -eq 0 ]] || die "run as root (or via sudo)"

log "preflight: kernel / OS"
. /etc/os-release
echo "    ${PRETTY_NAME:-unknown} | kernel $(uname -r)"

# --- 2. environment file -----------------------------------------------------
if [[ ! -f .env ]]; then
  log "creating .env from .env.example"
  cp .env.example .env
  chmod 600 .env
  echo "    EDIT .env before continuing: set MCORE_DNS_BIND_IP and MCORE_TUNNEL_UUID"
else
  log ".env already present"
fi

# --- 3. pin image digests ----------------------------------------------------
log "pinning image digests in compose.yaml"
bash scripts/pin-images.sh

# --- 4. tunnel credentials ---------------------------------------------------
log "checking cloudflared credentials"
mkdir -p cloudflared/credentials
chmod 700 cloudflared/credentials
if ! ls cloudflared/credentials/*.json >/dev/null 2>&1; then
  cat <<'EOF'
    No tunnel credentials found in cloudflared/credentials/.
    On a workstation with Cloudflare access:
        cloudflared tunnel login
        cloudflared tunnel create mcore-academy-lab
        cp ~/.cloudflared/<UUID>.json cloudflared/credentials/
    Then set `tunnel:` in cloudflared/config.yml and MCORE_TUNNEL_UUID in .env.
    The stack will still start; cloudflared will exit until credentials exist.
EOF
fi

# --- 5. unbound trust anchor -------------------------------------------------
log "seeding unbound root trust anchor volume"
docker volume create mcore-unbound-trust >/dev/null
UNBOUND_IMG="$(grep -E '^\s+image:\s+mvance/unbound' compose.yaml | awk '{print $2}')"
[[ -n "$UNBOUND_IMG" ]] || die "could not read unbound image from compose.yaml"

docker run --rm --entrypoint /bin/sh \
  -v mcore-unbound-trust:/var/lib/unbound \
  "$UNBOUND_IMG" -c '
    set -e
    if [ -s /var/lib/unbound/root.key ]; then
      echo "    root.key already present"
    elif [ -f /opt/unbound/etc/unbound/root.key ]; then
      cp /opt/unbound/etc/unbound/root.key /var/lib/unbound/root.key
      echo "    root.key copied from image"
    else
      unbound-anchor -a /var/lib/unbound/root.key
      echo "    root.key fetched via unbound-anchor"
    fi
    chmod 644 /var/lib/unbound/root.key
  '

# --- 6. adguard work volume --------------------------------------------------
log "creating adguard work volume"
docker volume create mcore-adguard-work >/dev/null

# --- 7. validate compose -----------------------------------------------------
log "validating compose.yaml"
docker compose config --quiet && echo "    compose.yaml OK"

# --- 8. integrity manifest ---------------------------------------------------
log "generating SHA256SUMS"
bash scripts/verify-integrity.sh --write

log "bootstrap complete."
cat <<EOF

Next steps (HUMAN APPROVAL REQUIRED before any live cutover):
  1. Set the AdGuard Home bcrypt password in adguardhome/AdGuardHome.yaml
  2. docker compose up -d
  3. bash scripts/selftest.sh
  4. Register the tunnel routes (see cloudflared/ROUTES.md)
  5. Only then point lab clients at ${MCORE_DNS_BIND_IP:-<MCORE_DNS_BIND_IP>}:53
EOF
