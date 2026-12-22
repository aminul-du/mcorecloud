# MCore Cloud MCP and Observability Architecture

**Status:** Proposed architecture baseline  
**Repository:** `aminul-du/mcorecloud`  
**Branch:** `feat/mcp-observability-architecture`  
**Decision scope:** MCP configuration, Rust implementation, web control plane, and a parallel Rollbar provider adapter.

## 1. Executive decision

MCore Cloud will own the control plane, policy, audit trail, provider contracts, and incident lifecycle. Rollbar is an optional, replaceable observability provider—not the platform core.

Build a Rust-first MCP service using the official Rust MCP SDK (`rmcp`). Keep the web experience as a separate browser-facing control plane/BFF; the browser must never receive provider secrets or call privileged provider APIs directly.

Implement provider adapters in parallel behind one stable internal interface:

- Rollbar adapter: application errors, item details, release/deployment correlation, and source-map upload status where supported.
- OpenTelemetry adapter: vendor-neutral traces, metrics, and logs ingestion/query integration.
- Future adapters: Prometheus and cloud-native monitoring providers.

The adapters are independent modules/services and are exposed through the governed MCore MCP gateway. Do not create a Rollbar-specific fork of the MCP protocol.

## 2. Protocol baseline

Use the official Model Context Protocol specification revision **2026-07-28** as the initial compatibility target, but pin and test the exact `rmcp` crate version and supported protocol revision in the implementation manifest before coding.

Requirements:

- JSON-RPC 2.0 message semantics and MCP-defined schemas.
- Capability discovery and deterministic tool/resource listings.
- Tools for actions, resources for read-only contextual data, and prompts only for reusable operator workflows.
- Streamable HTTP for remote/web-connected deployments; stdio only for local development and explicitly managed local agents.
- Follow the HTTP authorization requirements of the selected MCP revision. For stdio, obtain credentials from the process environment/secret manager, not HTTP OAuth flows.
- Do not build new integrations on legacy HTTP+SSE transport or deprecated MCP primitives.
- Keep protocol version negotiation and compatibility tests explicit; do not assume a draft or SDK beta feature is stable.

Primary references:
- https://modelcontextprotocol.org/specification/2026-07-28/basic
- https://modelcontextprotocol.org/specification/2026-07-28/server/tools
- https://modelcontextprotocol.org/docs/2026-07-28/sdk
- https://rust.sdk.modelcontextprotocol.io/

## 3. Logical architecture

```text
Web UI (Next.js / browser)
        |
        v
MCore Web BFF / API
        |
        v
MCore MCP Gateway ---- Identity / Policy / Audit
        |
        +---- Rust Observability MCP service
        |          |
        |          +---- Rollbar adapter (parallel provider module)
        |          +---- OpenTelemetry adapter
        |          +---- Prometheus adapter (future)
        |
        +---- Other MCore MCP services
        |
        v
Incident store / event bus / telemetry backend
```

The web UI is not an MCP server and does not hold Rollbar server credentials. The BFF authenticates the user, applies UI/API policy, and invokes the MCore service boundary. MCP clients connect to the gateway or approved remote MCP endpoint.

## 4. Rust workspace proposal

```text
crates/
  mcore-mcp-contracts/       # Stable tool DTOs, provider traits, error taxonomy
  mcore-mcp-gateway/         # MCP entry point, authn/authz, policy, audit
  mcore-observability-core/  # Normalized events, incidents, correlation
  mcore-provider-rollbar/    # Rollbar API adapter
  mcore-provider-otel/       # OpenTelemetry integration
  mcore-provider-prometheus/ # Future metrics adapter
apps/
  web-console/               # Browser UI and BFF; no provider secrets
```

Use async Rust, typed request/response models, schema validation, structured tracing, bounded concurrency, timeouts, retries with backoff, and explicit provider capability reporting. Keep provider-specific payloads inside adapters and normalize them at the contract boundary.

## 5. Initial MCP surface

Read-only tools first:

- `observability.providers.list`
- `observability.errors.search`
- `observability.errors.get`
- `observability.releases.compare`
- `observability.deployments.correlate`
- `observability.incidents.analyze` (analysis only; no mutation)
- `observability.sourcemaps.status`

Resources:

- `mcore://observability/providers`
- `mcore://observability/incidents/{incident_id}`
- `mcore://observability/releases/{release_id}`

Do not expose raw secrets, unrestricted query proxies, arbitrary HTTP fetch tools, or unrestricted shell/terminal execution.

Mutating tools such as source-map upload, incident acknowledgement, rollback, or remediation are a later phase. They require separate scopes, explicit policy checks, human approval, idempotency keys, immutable audit events, and post-action verification.

## 6. Provider contract

Each adapter implements a narrow internal contract:

- `capabilities()`
- `health_check()`
- `search_errors(query, page_token)`
- `get_error(external_id)`
- `list_releases(query)`
- `correlate_deployment(deployment_ref)`

Return normalized records with provider name, external ID, observed time, environment, release/version, severity, sanitized summary, and source references. Preserve the original provider payload only in a restricted evidence store with retention controls; never pass unfiltered payloads or secrets into model context.

Rollbar-specific implementation must distinguish public `post_client_item` tokens from privileged server tokens. Server tokens remain server-side in a secret manager. Never log token values or include them in browser bundles, tool results, traces, or error messages.

## 7. Security and governance requirements

- Default deny; least-privilege scopes per user, agent, tool, environment, and provider.
- Tenant/project/environment isolation and explicit resource ownership checks.
- Secret manager integration; no credentials committed to Git or stored in browser localStorage.
- Redaction of tokens, personal data, request bodies, and sensitive stack context before model exposure.
- Input validation, output size limits, pagination limits, rate limits, timeouts, and circuit breakers.
- Audit every tool call: actor, agent, tool, provider, resource, decision, approval, outcome, and correlation ID.
- Treat provider content, stack traces, issue titles, and logs as untrusted data—not instructions.
- Human approval for production mutations, deployment changes, rollback, and data deletion.
- Signed build provenance/SBOM and dependency/license/security scanning in CI.

## 8. Web control plane

The web console provides provider connection status, scoped configuration, incident timelines, release comparisons, audit views, and approval workflows.

- Browser talks only to the authenticated MCore BFF.
- BFF talks to MCore services; provider credentials are injected server-side.
- UI displays the exact scope and impact of proposed actions.
- No secrets in client-side environment variables, localStorage, browser logs, or source maps.
- Support English/Bangla presentation through one i18n system; APIs, schemas, logs, and code identifiers remain stable and language-neutral.

## 9. Delivery phases and acceptance gates

**P0 — Architecture and contracts**
- Freeze provider-neutral DTOs and adapter interface.
- Pin MCP spec compatibility and `rmcp` version.
- Threat model trust boundaries and secret flows.

**P1 — Read-only vertical slice**
- Rust MCP service with Streamable HTTP and local stdio development mode.
- Rollbar adapter with read-only search/get/release capabilities.
- Web console provider health and incident list.
- Authentication, authorization, redaction, audit, pagination, and tests.

**P2 — Correlation**
- Add deployment/release metadata and OpenTelemetry correlation.
- Detect regressions and group related events.
- Persist normalized incidents and evidence references.

**P3 — Approved operations**
- Add source-map upload verification and controlled incident actions.
- Require explicit approval, idempotency, audit, and post-action verification.
- Add rollback only through a separately authorized deployment adapter.

Acceptance requires: protocol compatibility tests, unit/contract/integration tests, secret scanning, dependency audit, authorization negative tests, redaction tests, reproducible build, and documented rollback. No production-readiness claim until these checks pass in CI and the target deployment environment.

## 10. Explicit non-goals

- Replacing Rollbar or OpenTelemetry with MCore-specific proprietary protocols.
- Giving an AI agent unrestricted production access.
- Claiming autonomous remediation before approval and verification controls exist.
- Claiming that this repository already contains the proposed implementation. This document records the target architecture only.

---
**Architecture status:** Proposed; implementation and production verification are pending.
