# cloudflared — tunnel routes (MCore Academy Lab)

`config.yml` in this directory handles **published applications** only.
Private network access is registered as a **CIDR route** via the CLI/API, not in YAML
(`warp-routing.enabled` was removed in cloudflared 2023.9.0 and now emits a warning).

## 1. Create the tunnel (once, on a workstation with Cloudflare access)

```bash
cloudflared tunnel login
cloudflared tunnel create mcore-academy-lab
# -> writes ~/.cloudflared/<UUID>.json and prints the UUID
```

Copy the credentials file into `cloudflared/credentials/<UUID>.json`, then set:

- `cloudflared/config.yml` → `tunnel: <UUID>` and `credentials-file: /etc/cloudflared/credentials/<UUID>.json`
- `.env` → `MCORE_TUNNEL_UUID=<UUID>`

## 2. Published applications (DNS records)

```bash
cloudflared tunnel route dns mcore-academy-lab dns3.mcoredns.com
cloudflared tunnel route dns mcore-academy-lab dns-metrics.mcoredns.com
```

Each creates a proxied `CNAME` → `<UUID>.cfargotunnel.com` in the `mcoredns.com` zone.

## 3. Private network route (the DNS bridge subnet)

```bash
cloudflared tunnel route ip add 172.28.50.0/24 mcore-academy-lab
cloudflared tunnel route ip show
```

This is what makes `172.28.50.20:3000` (AdGuard Home admin) and
`172.28.50.30:9153` (CoreDNS metrics) reachable to enrolled Cloudflare One
Client devices without any inbound firewall port on the Debian host.

## 4. Client-side requirements

- Cloudflare One Client (WARP) enrolled on the device.
- **Split Tunnels** must *include* `172.28.50.0/24` (default Exclude mode drops
  RFC 1918 traffic — remove `172.16.0.0/12` from the exclude list or switch to
  Include mode and add the CIDR).
- **Cloudflare Access** application on `dns3.mcoredns.com` with a policy
  restricted to the MCore lab identity group. Do not enable the route before
  the Access policy exists.

## 5. Private hostname resolution (optional, advanced)

To resolve `*.mcoredns.com.local` for remote devices, add a **Gateway resolver
policy** (Traffic controls → Resolver policies) matching host `in mcoredns.com.local`
with custom resolver `172.28.50.20`, routed `- Private` on the virtual network
assigned to this tunnel. The DNS server itself must be reachable via the CIDR
route above — which it is.

## 6. Outbound requirements

Only outbound `TCP/UDP 7844` to Cloudflare edge is needed. No inbound ports.
