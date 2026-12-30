#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MCore Academy Lab — dns0.mcoredns.com Standalone Bootstrap
# Host isolation: binds dns0 strictly to 127.0.0.10 (keeps dns1 isolated)
# ==============================================================================
BASE_DIR="${BASE_DIR:-/opt/mcore-dns0}"
DNS0_HOST_IP="${DNS0_HOST_IP:-127.0.0.10}"
DNS0_UI_PORT="${DNS0_UI_PORT:-3000}"

echo "[1/5] Creating isolated layout under ${BASE_DIR}..."
mkdir -p "${BASE_DIR}"/{coredns/zones,unbound,adguardhome/work,adguardhome/conf,cloudflared}

echo "[2/5] Writing CoreDNS, Unbound, and Cloudflared configs..."
cat <<'EOF' > "${BASE_DIR}/coredns/Corefile"
mcoredns.com.local:5330 {
    file /etc/coredns/zones/mcoredns.com.local.zone
    log
    errors
}

mcoresec.com.local:5330 {
    file /etc/coredns/zones/mcoresec.com.local.zone
    log
    errors
}
EOF

cat <<'EOF' > "${BASE_DIR}/coredns/zones/mcoredns.com.local.zone"
$ORIGIN mcoredns.com.local.
$TTL 300
@       IN SOA  dns0.mcoredns.com.local. admin.mcoredns.com. (
                2026123001 3600 900 604800 300 )
@       IN NS   dns0.mcoredns.com.local.
@       IN NS   dns1.mcoredns.com.local.
dns0    IN A    172.28.53.10
dns1    IN A    172.28.53.11
dns2    IN A    172.28.53.12
cdn     IN A    172.28.53.20
sdn     IN A    172.28.53.21
proxy   IN A    172.28.53.22
quic    IN A    172.28.53.23
EOF

cat <<'EOF' > "${BASE_DIR}/coredns/zones/mcoresec.com.local.zone"
$ORIGIN mcoresec.com.local.
$TTL 300
@       IN SOA  dns0.mcoredns.com.local. admin.mcoresec.com. (
                2026123001 3600 900 604800 300 )
@       IN NS   dns0.mcoredns.com.local.
aiops   IN A    172.28.53.40
api     IN A    172.28.53.41
smart   IN A    172.28.53.53
EOF

cat <<'EOF' > "${BASE_DIR}/unbound/unbound.conf"
server:
    verbosity: 1
    interface: 127.0.0.1
    port: 5310
    do-ip4: yes
    do-udp: yes
    do-tcp: yes
    access-control: 127.0.0.0/8 allow
    qname-minimisation: yes
    harden-dnssec-stripped: yes
    auto-trust-anchor-file: "/var/lib/unbound/root.key"
EOF

cat <<'EOF' > "${BASE_DIR}/cloudflared/config.yml"
tunnel: <YOUR_TUNNEL_ID>
credentials-file: /etc/cloudflared/<YOUR_TUNNEL_ID>.json

ingress:
  - hostname: dns0-admin.mcoredns.com
    service: http://127.0.0.1:80
  - service: http_status:404
EOF

echo "[3/5] Writing Dockerfile and supervisord.conf..."
cat <<'EOF' > "${BASE_DIR}/Dockerfile"
FROM coredns/coredns:1.12.0 AS coredns_bin
FROM adguard/adguardhome:v0.107.57 AS adguard_bin
FROM cloudflare/cloudflared:2025.11.1 AS cloudflared_bin

FROM debian:trixie-slim
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates supervisor unbound dns-root-data dnsutils \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /etc/coredns/zones /opt/adguardhome/work /opt/adguardhome/conf \
                /etc/cloudflared /etc/unbound/unbound.conf.d /var/log/supervisor

COPY --from=coredns_bin /coredns /usr/local/bin/coredns
COPY --from=adguard_bin /opt/adguardhome/AdGuardHome /opt/adguardhome/AdGuardHome
COPY --from=cloudflared_bin /usr/local/bin/cloudflared /usr/local/bin/cloudflared
COPY supervisord.conf /etc/supervisor/conf.d/mcore-dns0.conf

EXPOSE 53/tcp 53/udp 3000/tcp
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/mcore-dns0.conf"]
EOF

cat <<'EOF' > "${BASE_DIR}/supervisord.conf"
[supervisord]
nodaemon=true
user=root
logfile=/var/log/supervisor/supervisord.log
pidfile=/var/run/supervisord.pid

[program:unbound]
command=/usr/sbin/unbound -d -c /etc/unbound/unbound.conf
priority=10
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:coredns]
command=/usr/local/bin/coredns -conf /etc/coredns/Corefile
priority=20
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:adguardhome]
command=/opt/adguardhome/AdGuardHome --no-check-update -c /opt/adguardhome/conf/AdGuardHome.yaml -w /opt/adguardhome/work
priority=30
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:cloudflared]
command=/usr/local/bin/cloudflared tunnel --no-autoupdate --config /etc/cloudflared/config.yml run
priority=40
autorestart=true
startretries=5
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
EOF

echo "[4/5] Writing compose.yaml for mcore-dns0 (${DNS0_HOST_IP})..."
cat <<EOF > "${BASE_DIR}/compose.yaml"
name: mcore-dns0

services:
  mcore-dns0:
    build:
      context: .
      dockerfile: Dockerfile
    image: mcore/dns0-allinone:2026.12
    container_name: mcore-dns0
    hostname: dns0.mcoredns.com
    restart: unless-stopped
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
      - CHOWN
      - SETUID
      - SETGID
      - DAC_OVERRIDE
    ports:
      - "${DNS0_HOST_IP}:53:53/tcp"
      - "${DNS0_HOST_IP}:53:53/udp"
      - "${DNS0_HOST_IP}:${DNS0_UI_PORT}:3000/tcp"
    volumes:
      - ./coredns/Corefile:/etc/coredns/Corefile:ro
      - ./coredns/zones:/etc/coredns/zones:ro
      - ./unbound/unbound.conf:/etc/unbound/unbound.conf:ro
      - ./adguardhome/work:/opt/adguardhome/work
      - ./adguardhome/conf:/opt/adguardhome/conf
      - ./cloudflared:/etc/cloudflared:ro
EOF

echo "[5/5] Generating SHA-256 manifest..."
(
  cd "${BASE_DIR}"
  sha256sum compose.yaml Dockerfile supervisord.conf coredns/Corefile coredns/zones/*.zone unbound/unbound.conf > dns0-manifest.sha256
)

echo "Done! dns0 bundle ready in ${BASE_DIR}."
echo "Next steps:"
echo "  cd ${BASE_DIR} && docker compose up -d --build"
echo "  docker exec mcore-dns0 supervisorctl status"
echo "  dig @${DNS0_HOST_IP} dns0.mcoredns.com.local A +short"
