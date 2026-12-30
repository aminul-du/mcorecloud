# MCore Academy Lab — Private DNS Infrastructure

**Meticulous Core Ltd. (MCore)** · Founder ID `MCORE-FDR-AIS-001` · Aminul Islam Shamim
Authority: `mcoredns.com` · Authoritative private nameserver: `ns1.mcoredns.com.local`
Target host: **Debian 13.8 (Trixie)** · Docker Engine / Compose v2 · 2026 Q4 production standard

A self-hosted, vendor-native private DNS stack: recursive resolution, split-horizon
routing, smart filtering with anomaly logging, and Zero Trust admin access — with
**no inbound public firewall port**.

---

## 1. Architecture

```
                          ┌──────────────────────────── Cloudflare edge ────────────────────────────┐
                          │  Access (dns3.mcoredns.com)  ·  Tunnel  ·  Gateway resolver policy      │
                          └───────────────────────────────▲────────────────────────────────────────┘
                                                          │ outbound 7844 only (no inbound port)
   lab client ──53──▶  adguardhome 172.28.50.20  ──▶  cloudflared 172.28.50.40
   (LAN / loopback)      │  filter + query log + UI :3000
                          │
                          ├─ mcoredns.com.local / mcoredns.com ──▶ coredns 172.28.50.30
                          │                                          └─ fallthrough ──▶ unbound
                          └─ everything else ─────────────────────▶ unbound 172.28.50.10
                                                                     (recursive, DNSSEC, no forwarders)
```

| Container | Static IP | Role | Host port |
|---|---|---|---|
| `mcore-unbound` | 172.28.50.10 | Recursive resolver, DNSSEC validating | none |
| `mcore-adguard` | 172.28.50.20 | Smart DNS filter + anomaly UI | `MCORE_DNS_BIND_IP:53` (default loopback) |
| `mcore-coredns` | 172.28.50.30 | Authoritative `mcoredns.com.local`, split-horizon `mcoredns.com` | `127.0.0.1:5053` (test only) |
| `mcore-cloudflared` | 172.28.50.40 | Zero Trust connector | `127.0.0.1:20241` (metrics) |

Bridge: `mcore-dns` = `172.28.50.0/24`. All containers: `read_only: true`,
`no-new-privileges:true`, `cap_drop: [ALL]`, `cap_add: [NET_BIND_SERVICE]`.

---

## 2. Repository layout

```
mcore-private-dns/
├── compose.yaml                     # multi-container vendor-native stack
├── .env.example                     # bind IP + tunnel UUID
├── coredns/
│   ├── Corefile                     # authoritative + split-horizon server blocks
│   └── zones/
│       ├── mcoredns.com.local.zone  # private zone
│       └── mcoredns.com.zone        # internal view of the public zone
├── unbound/unbound.conf             # recursive resolver, DNSSEC, rebinding protection
├── adguardhome/AdGuardHome.yaml     # filter, blocklists, upstream chain, query log
├── cloudflared/
│   ├── config.yml                   # published-app ingress (no warp-routing)
│   └── ROUTES.md                    # CIDR route + Access + client requirements
├── scripts/
│   ├── pin-images.sh                # resolve + pin @sha256 digests
│   ├── bootstrap.sh                 # one-shot host bootstrap
│   ├── selftest.sh                  # layered PASS/FAIL verification
│   ├── audit-export.sh              # JSON / CSV / syslog export bundle
│   └── verify-integrity.sh          # SHA256SUMS write + verify
├── systemd/mcore-dns-stack.service  # boot ordering
└── docs/
    ├── ARCHITECTURE.md
    ├── RUNBOOK.md
    └── APPROVAL-GATE.md
```

---

## 3. Upstream vendor sources (official `git clone` URLs)

| Component | Upstream repository | Docker image |
|---|---|---|
| CoreDNS | `https://github.com/coredns/coredns.git` | `coredns/coredns` |
| Unbound | `https://github.com/NLnetLabs/unbound.git` | `mvance/unbound` (`https://github.com/MatthewVance/unbound-docker.git`) |
| AdGuard Home | `https://github.com/AdguardTeam/AdGuardHome.git` | `adguard/adguardhome` |
| cloudflared | `https://github.com/cloudflare/cloudflared.git` | `cloudflare/cloudflared` |

Lab bootstrap (your own repo — substitute the real remote):

```bash
git clone git@github.com:<your-org>/mcore-academy-lab.git
cd mcore-academy-lab/mcore-private-dns
```

Vendor source checkout (optional, for audit / version pinning):

```bash
git clone --depth 1 --branch v1.12.1 https://github.com/coredns/coredns.git
git clone --depth 1 --branch release-1.22.0 https://github.com/NLnetLabs/unbound.git
git clone --depth 1 --branch v0.107.65 https://github.com/AdguardTeam/AdGuardHome.git
git clone --depth 1 --branch 2026.12.0 https://github.com/cloudflare/cloudflared.git
```

> Image tags in `compose.yaml` are pinned to explicit semantic versions. Run
> `scripts/pin-images.sh` on the target host to resolve and substitute the real
> `@sha256:` digests — `:latest` is never used.

---

## 4. Quick start (Gate A — host-local, reversible)

```bash
# 1. Preflight + pin digests + seed trust anchor + write SHA256SUMS
sudo bash scripts/bootstrap.sh

# 2. Set the AdGuard Home admin password hash
htpasswd -bnBC 10 "" 'YOUR_STRONG_PASSWORD' | tr -d ':\n'
#    paste into adguardhome/AdGuardHome.yaml -> users[0].password

# 3. Start the stack
docker compose up -d

# 4. Verify every layer
bash scripts/selftest.sh

# 5. Export the audit bundle
bash scripts/audit-export.sh
```

Install as a systemd unit:

```bash
sudo cp systemd/mcore-dns-stack.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now mcore-dns-stack.service
```

---

## 5. Verification & anomaly reporting

See `docs/RUNBOOK.md` for the full procedure. Short form:

```bash
# authoritative zone
dig @127.0.0.1 -p 5053 ns1.mcoredns.com.local A
dig @127.0.0.1 -p 5053 dns3.mcoredns.com.local A

# filtered path (client-facing)
dig @127.0.0.1 -p 53 ns1.mcoredns.com.local A
dig @127.0.0.1 -p 53 doubleclick.net A          # -> blocked

# recursion
docker exec mcore-unbound drill -Q @127.0.0.1 -p 53 cloudflare.com A

# tunnel readiness
curl -fsS http://127.0.0.1:20241/ready

# audit bundle (JSON / CSV / syslog)
bash scripts/audit-export.sh
journalctl -t mcore-dns --since '1 hour ago'

# integrity
bash scripts/verify-integrity.sh
```

---

## 6. Human approval gate

**No live DNS cutover and no Cloudflare account mutation is performed without
explicit approval.** Gate A (local stack) is reversible and host-local. Gate B
(Cloudflare tunnel, DNS records, Access, resolver policy) and Gate C (client
cutover) require written approval — see `docs/APPROVAL-GATE.md`.
