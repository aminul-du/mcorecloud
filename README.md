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

## Documentation

- [Dynamic documentation index](docs/INDEX.md) — architecture, integration, deployment and engineering guidance.

## Architecture specifications

- [MCore Cloud MCP and Observability Architecture](docs/architecture/MCORE-CLOUD-MCP-OBSERVABILITY-ARCHITECTURE.md) — MCP protocol, Rust workspace, observability providers, security and delivery gates.
- [Integrated MCore Cloud + GCM + MCP Build Architecture](docs/architecture/MCORE-CLOUD-GCM-MCP-INTEGRATED-BUILD-ARCHITECTURE.md) — product boundaries, isolated MCP gateway, GCM integration, Git-native application lifecycle, provider-neutral infrastructure model, trust boundaries and phased implementation.

MCore GCM remains a separately versioned control-plane project in [aminul-du/MCoreCloud-Unified-Kernel](https://github.com/aminul-du/MCoreCloud-Unified-Kernel). The MCP hostname mcp.mcoreai.cloud is a target endpoint identity; its live runtime/authentication status is not asserted here.

**Status:** Architecture baseline only. The specifications do not claim that runtime services or provider integrations have been implemented or production-verified.

## Local runnable baseline

A minimal Rust API starter and Debian 13.8 OCI runtime profile are included.

See [Local Quickstart](docs/LOCAL-QUICKSTART.md). Run with:

```bash
docker compose up --build -d
curl --fail http://127.0.0.1:8080/healthz
```

The starter is a smoke-test foundation, not a production cloud platform. See the architecture documents for phased implementation and explicit boundaries.

## Repository engineering baseline

- Rust workspace with stable toolchain, formatting and Clippy gates.
- Debian 13.8 userspace container, non-root runtime, read-only root filesystem in Compose, dropped Linux capabilities and health check.
- GitHub Actions CI for formatting, lint and tests.
- Git-native delivery: protected source branches, PR review and explicit production approval.
- OCI portability: validate amd64 and arm64; containers share the host kernel.
