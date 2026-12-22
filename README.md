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
