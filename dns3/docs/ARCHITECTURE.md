# Architecture — MCore Academy Lab Private DNS

## 1. Resolution path

| Query | Path | Answer source |
|---|---|---|
| `*.mcoredns.com.local` | client → AdGuard → CoreDNS | `mcoredns.com.local.zone` (authoritative) |
| `mcoredns.com` (internal names) | client → AdGuard → CoreDNS | `mcoredns.com.zone` (split-horizon view) |
| `mcoredns.com` (not in internal view) | client → AdGuard → CoreDNS → fallthrough → Unbound | public DNS |
| any other name | client → AdGuard → Unbound | full recursion from root |
| blocked name | client → AdGuard | `0.0.0.0` / NXDOMAIN (filter) |

AdGuard Home upstream syntax used in `AdGuardHome.yaml`:

```yaml
upstream_dns:
  - "[/mcoredns.com.local/]172.28.50.30:53"
  - "[/mcoredns.com/]172.28.50.30:53"
  - "172.28.50.10:53"
```

## 2. Why this split

- **AdGuard Home** is the only client-facing resolver: filtering, query log,
  anomaly detection, per-client statistics, and the admin UI.
- **CoreDNS** is authoritative only. It never recurses for the private zone
  (NXDOMAIN for unknown names), and only falls through for the public zone so
  the internal view can coexist with real public records.
- **Unbound** is a pure recursive resolver with no forwarders — full DNSSEC
  validation from the root, qname minimisation, and `private-address`
  rebinding protection.
- **cloudflared** is outbound-only. It publishes the admin UI and metrics over
  Cloudflare Access and carries the `172.28.50.0/24` private CIDR route.

## 3. Network isolation

| Property | Value |
|---|---|
| Bridge network | `mcore-dns` — `172.28.50.0/24`, gateway `172.28.50.1` |
| Static addressing | `.10` unbound, `.20` adguard, `.30` coredns, `.40` cloudflared |
| Root filesystem | `read_only: true` on all four services |
| Privilege escalation | `no-new-privileges:true` |
| Capabilities | `cap_drop: [ALL]`, `cap_add: [NET_BIND_SERVICE]` only |
| Writable state | named volumes (`mcore-unbound-trust`, `mcore-adguard-work`) + `tmpfs` |
| Host port exposure | loopback only; DNS/53 bound to `MCORE_DNS_BIND_IP` (never `0.0.0.0`) |

## 4. Trust boundaries

1. **Lab client → AdGuard Home** — plain DNS on the LAN. Filtering and logging
   happen here. This is the only internet-facing-in-the-LAN surface.
2. **AdGuard Home → CoreDNS / Unbound** — bridge-internal only; Unbound's
   `access-control` refuses everything outside `172.28.50.0/24` and `127.0.0.0/8`.
3. **cloudflared → Cloudflare edge** — outbound 7844 only. No inbound port.
   Admin UI (`:3000`) is never published to the host.
4. **Remote user → admin UI** — Cloudflare One Client → Access policy →
   tunnel → `172.28.50.20:3000`.

## 5. Failure modes

| Symptom | Likely cause | Check |
|---|---|---|
| Private names NXDOMAIN | CoreDNS down or zone syntax error | `docker logs mcore-coredns` |
| Public names SERVFAIL | Unbound trust anchor missing | `docker logs mcore-unbound` |
| Everything blocked | AdGuard filter list over-broad | AdGuard UI → Query log |
| Admin UI unreachable | Tunnel down / Access policy | `curl 127.0.0.1:20241/ready` |
| `dig` timeout on :53 | `MCORE_DNS_BIND_IP` not set to LAN address | `.env` |
