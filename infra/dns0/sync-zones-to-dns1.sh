#!/usr/bin/env bash
set -euo pipefail

DNS1_HOST="${DNS1_HOST:-<DNS1_IP>}"
SSH_KEY="${HOME}/.ssh/id_mcore_dns_sync"
SRC="/opt/mcore-dns0/coredns/zones/"
DST="/opt/mcore-dns1/coredns/zones/"

# 1. Generate primary SHA-256 manifest
(cd "${SRC}" && sha256sum *.zone > zones.sha256)

# 2. Sync zones to dns1 over internal SSH
rsync -az --delete -e "ssh -i ${SSH_KEY}" "${SRC}" "mcoreai@${DNS1_HOST}:${DST}"

# 3. Verify identical SHA-256 checksums on dns1
ssh -i "${SSH_KEY}" "mcoreai@${DNS1_HOST}" "cd ${DST} && sha256sum -c zones.sha256"

# 4. Reload CoreDNS on dns1 (zero-downtime reload via SIGUSR1 if running)
ssh -i "${SSH_KEY}" "mcoreai@${DNS1_HOST}" "docker kill --signal=SIGUSR1 mcore-dns1-auth 2>/dev/null || true"
echo "Zone sync dns0 -> dns1 complete and verified."
