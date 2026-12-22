# MCore Cloud — local quickstart

## Prerequisites
- Git
- Docker Engine with Compose v2 (or compatible Podman Compose)
- Internet access for the first image build

## Clone and run
```bash
git clone https://github.com/aminul-du/mcorecloud.git
cd mcorecloud
git checkout feat/mcp-observability-architecture
docker compose up --build -d
```

## Verify
```bash
curl --fail http://127.0.0.1:8080/healthz
curl --fail http://127.0.0.1:8080/readyz
curl --fail http://127.0.0.1:8080/version
```

## Stop
```bash
docker compose down
```

## Native Rust development
Install the stable Rust toolchain, then run:
```bash
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cargo run -p mcore-api
```

## Debian and kernel model
The image uses Debian 13.8 userspace. OCI containers do not boot an independent Linux kernel: they share the host kernel. Validate the host kernel against the Linux 6.12 LTS compatibility baseline and test amd64 and arm64. Inspect the host with `cat /etc/os-release` and `uname -r`. Host kernel security updates and reboots are managed on the host, not by rebuilding this image.

## Current scope
This starter includes a minimal Rust HTTP service, health/readiness/version endpoints, a non-root Debian runtime image, a hardened local Compose profile and this clone/run path. It is not yet a production MCP gateway or cloud control plane. Authentication, persistence, GitHub App integration, isolated build workers and real deployment adapters remain future implementation phases.
