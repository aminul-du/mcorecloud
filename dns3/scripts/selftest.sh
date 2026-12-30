#!/usr/bin/env bash
# =============================================================================
# MCore Academy Lab — DNS self-test / verification
# Exercises every layer of the stack and prints PASS/FAIL per check.
# =============================================================================
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
PASS=0; FAIL=0

ok()   { printf '  \033[1;32mPASS\033[0m  %s\n' "$*"; PASS=$((PASS+1)); }
bad()  { printf '  \033[1;31mFAIL\033[0m  %s\n' "$*"; FAIL=$((FAIL+1)); }

need() { command -v "$1" >/dev/null 2>&1; }

echo "== 1. container health ================================================"
for c in mcore-unbound mcore-coredns mcore-adguard mcore-cloudflared; do
  state="$(docker inspect -f '{{.State.Status}}' "$c" 2>/dev/null || echo missing)"
  [[ "$state" == "running" ]] && ok "$c running" || bad "$c state=$state"
done

echo
echo "== 2. CoreDNS authoritative (127.0.0.1:5353) =========================="
if need dig; then
  out="$(dig +short @127.0.0.1 -p 5353 ns1.mcoredns.com.local A 2>/dev/null)"
  [[ "$out" == "172.28.53.30" ]] && ok "ns1.mcoredns.com.local -> $out" || bad "ns1.mcoredns.com.local -> '${out:-empty}'"

  out="$(dig +short @127.0.0.1 -p 5353 dns3.mcoredns.com.local A 2>/dev/null)"
  [[ "$out" == "172.28.53.20" ]] && ok "dns3.mcoredns.com.local -> $out" || bad "dns3.mcoredns.com.local -> '${out:-empty}'"

  out="$(dig +short @127.0.0.1 -p 5353 soa mcoredns.com.local 2>/dev/null | head -1)"
  [[ -n "$out" ]] && ok "SOA mcoredns.com.local present" || bad "SOA mcoredns.com.local missing"

  # split-horizon: internal view of the public apex
  out="$(dig +short @127.0.0.1 -p 5353 mcoredns.com A 2>/dev/null)"
  [[ "$out" == "172.28.53.30" ]] && ok "split-horizon mcoredns.com -> $out" || bad "split-horizon mcoredns.com -> '${out:-empty}'"
else
  bad "dig not installed (apt install dnsutils)"
fi

echo
echo "== 3. Unbound recursion (inside container) ============================"
if docker exec mcore-unbound drill -Q @127.0.0.1 -p 53 . NS >/dev/null 2>&1; then
  ok "unbound answers root NS query"
else
  bad "unbound did not answer root NS query"
fi
if docker exec mcore-unbound drill -Q @127.0.0.1 -p 53 cloudflare.com A >/dev/null 2>&1; then
  ok "unbound resolves public name"
else
  bad "unbound failed to resolve public name"
fi

echo
echo "== 4. AdGuard Home filtering (127.0.0.1:53) ==========================="
if need dig; then
  out="$(dig +short @127.0.0.1 -p 53 ns1.mcoredns.com.local A 2>/dev/null)"
  [[ "$out" == "172.28.53.30" ]] && ok "private zone via AdGuard -> $out" || bad "private zone via AdGuard -> '${out:-empty}'"

  out="$(dig +short @127.0.0.1 -p 53 doubleclick.net A 2>/dev/null)"
  if [[ -z "$out" || "$out" == "0.0.0.0" ]]; then
    ok "policy blocklist active (doubleclick.net blocked)"
  else
    bad "policy blocklist NOT active (doubleclick.net -> $out)"
  fi
fi

echo
echo "== 5. cloudflared readiness ==========================================="
if need curl; then
  if curl -fsS --max-time 5 http://127.0.0.1:20241/ready >/dev/null 2>&1; then
    ok "cloudflared /ready = 200"
  else
    bad "cloudflared /ready not reachable (tunnel not connected?)"
  fi
else
  bad "curl not installed"
fi

echo
echo "== 6. integrity manifest =============================================="
if bash scripts/verify-integrity.sh >/dev/null 2>&1; then
  ok "SHA256SUMS verified"
else
  bad "SHA256SUMS mismatch — run: bash scripts/verify-integrity.sh"
fi

echo
echo "-----------------------------------------------------------------------"
echo "  PASS=${PASS}  FAIL=${FAIL}"
[[ $FAIL -eq 0 ]] || exit 1
