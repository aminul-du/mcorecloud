# MCore Cloud

MCore Cloud is the MCore-owned, vendor-neutral cloud control and intelligence platform.

## Product direction

MCore Cloud aims to turn a natural-language request or Git repository into a tested, previewable and deployable website/application through governed MCP workflows. Users review architecture, provider, region, cost and security before approving billable or production changes. The long-term platform also operates, monitors and helps migrate those deployments.

## Architecture direction

- Rust-first services and MCP integration.
- A governed MCore MCP gateway with least-privilege access, policy enforcement and immutable audit evidence.
- A separate web control plane/BFF; browser clients never hold provider secrets.
- Independent provider adapter families: deployment/hosting, cloud infrastructure, networking/storage, and observability.
- Rollbar is a replaceable observability adapter; OpenTelemetry provides vendor-neutral telemetry integration.
- Human approval and post-action verification for production mutations.

## Architecture specification

See [MCore Cloud MCP and Observability Architecture](docs/architecture/MCORE-CLOUD-MCP-OBSERVABILITY-ARCHITECTURE.md) for the complete target architecture, including the one-request website/application delivery north star, MCP tool families, provider adapters, security controls and delivery gates.

**Status:** Architecture baseline only. The specification does not claim that runtime services or provider integrations have been implemented or production-verified.


## Local runnable baseline

A minimal Rust API starter and Debian 13.8 OCI runtime profile are now included.

See [Local Quickstart](docs/LOCAL-QUICKSTART.md). Run with:

```bash
docker compose up --build -d
curl --fail http://127.0.0.1:8080/healthz
```

The starter is a smoke-test foundation, not a production cloud platform. See the architecture document for the phased implementation plan and explicit boundaries.

## Repository engineering baseline

- Rust workspace with stable toolchain, formatting and Clippy gates.
- Debian 13.8 userspace container, non-root runtime, read-only root filesystem in Compose, dropped Linux capabilities and health check.
- GitHub Actions CI for formatting, lint and tests.
- Git-native delivery: protected source branches, PR review and explicit production approval.
- OCI portability: validate amd64 and arm64; containers share the host kernel.
