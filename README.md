# MCore Cloud

MCore Cloud is the repository for the MCore-owned, vendor-neutral cloud control and intelligence platform.

## Architecture direction

- Rust-first services and MCP integration.
- A governed MCore MCP gateway with least-privilege access and immutable audit evidence.
- A separate web control plane/BFF; browser clients never hold provider secrets.
- Replaceable observability adapters, beginning with Rollbar and OpenTelemetry.
- Human approval and post-action verification for production mutations.

## Architecture specification

See [MCore Cloud MCP and Observability Architecture](docs/architecture/MCORE-CLOUD-MCP-OBSERVABILITY-ARCHITECTURE.md) for the proposed protocol baseline, Rust workspace, parallel provider-adapter model, web boundary, security requirements, MCP surface, and delivery gates.

**Status:** Architecture baseline only. The specification does not claim that these services have been implemented or production-verified.
