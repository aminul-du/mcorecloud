# Runbook — Verification, Anomaly Reporting & Integrity

## 1. Verification (`dig` / `drill`)

### 1.1 Authoritative private zone (CoreDNS, loopback test listener)

```bash
dig @127.0.0.1 -p 5353 ns1.mcoredns.com.local A        # -> 172.28.53.30
dig @127.0.0.1 -p 5353 dns3.mcoredns.com.local A       # -> 172.28.53.20
dig @127.0.0.1 -p 5353 soa mcoredns.com.local
dig @127.0.0.1 -p 5353 mcoredns.com A                  # split-horizon -> 172.28.53.30
```

### 1.2 Client-facing path (AdGuard Home, port 53)

```bash
dig @127.0.0.1 -p 53 ns1.mcoredns.com.local A          # -> 172.28.53.30
dig @127.0.0.1 -p 53 doubleclick.net A                 # -> 0.0.0.0 (blocked)
dig @127.0.0.1 -p 53 cloudflare.com A                  # -> public answer
```

### 1.3 Recursion (Unbound, inside the container)

```bash
docker exec mcore-unbound drill -Q @127.0.0.1 -p 53 . NS
docker exec mcore-unbound drill -Q @127.0.0.1 -p 53 cloudflare.com A
docker exec mcore-unbound drill -Q @127.0.0.1 -p 53 dnssec-failed.org A   # expect SERVFAIL
```

### 1.4 Tunnel readiness

```bash
curl -fsS http://127.0.0.1:20241/ready && echo "tunnel ready"
docker logs --tail 50 mcore-cloudflared
```

### 1.5 Full layered self-test

```bash
bash scripts/selftest.sh     # PASS/FAIL per layer, exit 1 on any FAIL
```

---

## 2. Anomaly reporting & automated blocking

### 2.1 Where anomalies live

| Source | Location | Contents |
|---|---|---|
| AdGuard query log | `mcore-adguard-work` volume → `/opt/adguardhome/work/data/querylog.json` | every query, client IP, reason, upstream, elapsed ms |
| AdGuard statistics | same volume → `stats.db` | per-client / per-domain aggregates |
| Unbound log | `docker logs mcore-unbound` | recursion + DNSSEC validation failures |
| CoreDNS log | `docker logs mcore-coredns` | denials and errors in the private zones |
| Syslog | `journalctl -t mcore-dns` | exported anomaly lines |

### 2.2 Export bundle (JSON / CSV / Syslog)

```bash
bash scripts/audit-export.sh
# -> audit-export/<UTC-timestamp>/
#      querylog.json            raw AdGuard query log
#      querylog.csv             time,client,question,type,answer,reason,elapsedMs,upstream
#      anomaly-summary.json     blocked/rewritten counts grouped by reason
#      resolution-snapshot.txt  live dig output for the key names
#      SHA256SUMS               hash of every file in the bundle
```

Syslog lines are emitted with tag `mcore-dns`:

```bash
journalctl -t mcore-dns --since '1 hour ago' --no-pager
```

### 2.3 Automated domain blocking

AdGuard Home applies three layers, in order:

1. **Blocklists** (`filtering.filters`) — AdGuard DNS filter, Popup Hosts,
   URLHaus malicious, Phishing Army. Refreshed every 24h.
2. **User rules** (`filtering.user_rules`) — lab policy blocklist, e.g.
   `||doubleclick.net^`. Add a rule here to block a domain immediately.
3. **Allow rules** — `@@||mcoredns.com.local^$important` and
   `@@||mcoredns.com^$important` guarantee the private zones are never blocked.

To block a domain on the fly (no restart required):

```bash
# via the admin UI (Query log -> Block), or by appending to user_rules and
# reloading the config:
docker exec mcore-adguard kill -HUP 1
```

### 2.4 Anomaly triage procedure

1. `bash scripts/audit-export.sh` — capture the bundle.
2. Inspect `anomaly-summary.json` for a spike in a single `reason`.
3. `jq -r '.data[] | select(.Reason=="FilteredBlackList") | .QH' querylog.json | sort | uniq -c | sort -rn | head`
4. If a legitimate domain is blocked → add an allow rule (`@@||domain^`).
5. If a new malicious domain appears → add a block rule (`||domain^`) and note
   it in the lab report.
6. Re-run `bash scripts/selftest.sh` and re-export.

---

## 3. SHA-256 integrity verification

```bash
# generate / refresh the manifest after any config edit
bash scripts/verify-integrity.sh --write

# verify
bash scripts/verify-integrity.sh
# -> "integrity OK: all N files match SHA256SUMS"

# manual check of a single file
sha256sum compose.yaml
grep compose.yaml SHA256SUMS
```

The manifest covers `compose.yaml`, `.env.example`, `coredns/Corefile`, both zone
files, `unbound/unbound.conf`, `adguardhome/AdGuardHome.yaml`,
`cloudflared/config.yml`, all scripts, and the systemd unit.

Every audit export bundle carries its own `SHA256SUMS`:

```bash
cd audit-export/<timestamp> && sha256sum -c SHA256SUMS
```

---

## 4. Common operations

```bash
docker compose ps
docker compose logs -f mcore-adguard
docker compose restart mcore-coredns
docker compose down && docker compose up -d

# zone reload (CoreDNS watches the zone file, reload 30s)
# after editing a zone: bump the SOA serial, then wait <=30s or:
docker compose restart mcore-coredns
```

## 5. Rollback

```bash
docker compose down
# restore the previous DHCP DNS option / client resolver config
cloudflared tunnel route ip delete 172.28.53.0/24
cloudflared tunnel delete mcore-academy-lab
```
