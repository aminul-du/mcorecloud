FROM coredns/coredns:1.12.0 AS coredns_bin
FROM adguard/adguardhome:v0.107.57 AS adguard_bin
FROM cloudflare/cloudflared:2025.11.1 AS cloudflared_bin

FROM debian:trixie-slim
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates supervisor unbound dns-root-data dnsutils \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/lib/unbound /etc/coredns/zones /opt/adguardhome/work /opt/adguardhome/conf \
                /etc/cloudflared /etc/unbound/unbound.conf.d /var/log/supervisor \
    && (cp /usr/share/dns/root.key /var/lib/unbound/root.key 2>/dev/null || true) \
    && chown -R unbound:unbound /var/lib/unbound

COPY --from=coredns_bin /coredns /usr/local/bin/coredns
COPY --from=adguard_bin /opt/adguardhome/AdGuardHome /opt/adguardhome/AdGuardHome
COPY --from=cloudflared_bin /usr/local/bin/cloudflared /usr/local/bin/cloudflared
COPY supervisord.conf /etc/supervisor/conf.d/mcore-dns0.conf

EXPOSE 53/tcp 53/udp 3000/tcp
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/mcore-dns0.conf"]
