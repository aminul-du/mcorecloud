# Human Approval Gate — MCore Academy Lab

**No live cutover and no Cloudflare account mutation happens without explicit
written approval from Aminul Islam Shamim (MCORE-FDR-AIS-001).**

## Gate A — Local stack start (host-local, reversible)

| Action | Command | Reversible? |
|---|---|---|
| Pin image digests | `bash scripts/pin-images.sh` | yes (re-run) |
| Start containers | `docker compose up -d` | yes (`docker compose down`) |
| Self-test | `bash scripts/selftest.sh` | read-only |
| Audit export | `bash scripts/audit-export.sh` | read-only |

Gate A touches only the lab host. It does **not** change any DNS record, any
Cloudflare account setting, or any client resolver configuration.

## Gate B — Cloudflare account changes (REQUIRES APPROVAL)

These mutate the Cloudflare account `41903f4febb2c66dffd4ffcae558e692`:

1. `cloudflared tunnel create mcore-academy-lab` — creates a tunnel object.
2. `cloudflared tunnel route dns ... dns3.mcoredns.com` — creates a proxied
   `CNAME` in the `mcoredns.com` zone.
3. `cloudflared tunnel route dns ... dns-metrics.mcoredns.com` — same.
4. `cloudflared tunnel route ip add 172.28.53.0/24 mcore-academy-lab` — creates
   a private CIDR route.
5. Cloudflare Access application + policy for `dns3.mcoredns.com`.
6. Gateway resolver policy for `mcoredns.com.local` (optional).

**Preconditions before Gate B is opened:**

- [ ] Gate A self-test passes with `FAIL=0`
- [ ] Cloudflare Access policy exists for `dns3.mcoredns.com`
- [ ] Tunnel credentials JSON is in place and `config.yml` UUID matches
- [ ] `SHA256SUMS` verified
- [ ] Written approval recorded (ticket / signed change note)

## Gate C — Live DNS cutover (REQUIRES APPROVAL)

Pointing lab clients at `MCORE_DNS_BIND_IP:53`:

- [ ] `MCORE_DNS_BIND_IP` set to the lab host's LAN address (never `0.0.0.0`)
- [ ] Rollback path documented: revert DHCP option 6 to the previous resolver
- [ ] Cutover window agreed and announced to lab users
- [ ] Post-cutover verification: `bash scripts/selftest.sh` + `audit-export.sh`

## Rollback

```bash
docker compose down                 # stop the stack
# restore previous DHCP DNS option / resolver config on lab clients
cloudflared tunnel route ip delete 172.28.53.0/24   # if Gate B was executed
cloudflared tunnel delete mcore-academy-lab         # full teardown
```
