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

## 11. Complete MCore Cloud platform architecture

The observability vertical slice is one subsystem of MCore Cloud, not the whole cloud platform. The platform is organized into planes with explicit contracts:

- **Experience plane:** web console, CLI, API clients, operator workflows, Bangla/English localization.
- **API and identity plane:** web BFF, API gateway, OIDC identity integration, service identities, tenant/project/environment context.
- **MCP intelligence plane:** MCP gateway, tool registry, resource registry, policy enforcement, agent-to-tool authorization, context filtering.
- **Control plane:** desired-state API, inventory, provider orchestration, scheduling, policy evaluation, reconciliation loops, lifecycle workflows.
- **Provider integration plane:** adapters for compute, virtualization, Kubernetes, networking, storage, DNS, CDN, secrets, billing, and observability.
- **Execution plane:** isolated workers and provider-native APIs; no model-generated shell command is executed directly against production.
- **Data and event plane:** PostgreSQL control metadata, event stream, telemetry backends, object/evidence storage, cache and search indexes.
- **Governance plane:** audit, approvals, policy-as-code, compliance evidence, cost controls, security posture, backup and recovery.

## 12. Cloud and infrastructure domain modules

Keep provider-specific APIs behind adapters and normalized MCore contracts. Initial domains:

1. **Compute and virtualization:** VM lifecycle, images, flavors, quotas, placement, snapshots, host health; adapters can later cover Ganeti, Proxmox, OpenStack, and public-cloud compute.
2. **Containers:** Kubernetes cluster inventory, namespaces, workloads, deployments, autoscaling and policy; cluster credentials remain scoped and server-side.
3. **Network:** VPC/VNet, subnets, routes, security groups/firewalls, load balancers, NAT, IPAM, BGP/peering and connectivity health. Network changes require plan/preview and approval.
4. **Storage and data:** block, object and file storage, volume lifecycle, encryption, backup policy, restore testing, retention and data classification.
5. **Edge and delivery:** DNS, CDN, TLS certificate lifecycle, WAF and traffic steering through provider adapters.
6. **Identity and secrets:** federated identity, workload identity, role bindings, secret references and rotation workflows; never persist plaintext secrets in MCore metadata.
7. **Cost and capacity:** usage ingestion, budgets, quota forecasting, rightsizing recommendations and anomaly detection. Recommendations are advisory until approved.
8. **Observability and incident response:** normalized logs, metrics, traces, errors, alerts, release/deployment correlation, incident timelines and evidence.

Every domain exposes inventory/read operations before lifecycle mutations. Provider capabilities are declared explicitly; unsupported features must return a typed unsupported-capability result, not silently emulate behavior.

## 13. Desired state, orchestration and reconciliation

- Store desired configuration separately from observed provider state.
- Use versioned, validated resource specifications and explicit ownership/tenant boundaries.
- Generate a human-readable execution plan with affected resources, blast radius, estimated cost and rollback limits before applying changes.
- Reconcile drift through bounded, idempotent workflows; never let an agent continuously mutate production without a policy and approval envelope.
- Use durable workflow state, retries with backoff, deadlines, cancellation, compensation steps and dead-letter handling.
- Require idempotency keys and provider operation IDs for every mutation; record before/after state and verify the observed result.
- Keep long-running operations asynchronous and expose status through resources/events rather than holding an MCP request open indefinitely.

## 14. MCP configuration and tool governance

Maintain version-controlled MCP server manifests per environment. Each server declaration records its transport, endpoint or launch command, protocol compatibility, authentication mode, owner, allowed tenants, enabled tools/resources, required scopes, timeout, rate limit, data classification and health check.

Separate local developer configuration from shared staging/production configuration. Local stdio servers may use developer-managed environment variables; remote servers use authenticated Streamable HTTP and server-side secret injection. Never commit credentials, tokens, private endpoints that are security-sensitive, or local absolute paths.

Tool registry rules:
- Namespaced stable names, such as cloud.compute.instances.list and observability.errors.search.
- JSON-schema input/output validation, bounded result sizes and pagination.
- Read-only and mutating scopes separated at registration time.
- Tool descriptions state side effects, data sensitivity, required scope and approval class.
- Tool calls receive a signed or trusted execution context containing actor, agent, tenant, project, environment and correlation ID.
- Provider output is untrusted data. Prompt injection inside logs, issue titles, metadata or resource descriptions must not change tool policy.
- Disable tools by policy or provider health without removing the stable public contract.

## 15. Data architecture and event contracts

Recommended logical stores (select concrete products only after workload validation):

- PostgreSQL: tenants, projects, resource inventory metadata, desired state, policies, approvals, workflow state and audit indexes.
- NATS JetStream or another durable event bus: resource changes, provider events, workflow transitions and incident events.
- OpenTelemetry-compatible telemetry backend: high-volume metrics, traces and logs; do not duplicate raw telemetry into the relational control database.
- Object storage: encrypted evidence bundles, exported reports, backup artifacts and restricted provider payloads with retention controls.
- Redis-compatible cache only for ephemeral, reconstructible state; never use cache as the source of truth for approvals or audit.

Define versioned event envelopes with event_id, event_type, schema_version, occurred_at, tenant_id, project_id, actor, correlation_id, causation_id, source_provider and payload reference. Enforce schema compatibility and replay safety.

## 16. Reliability, resilience and disaster recovery

- Define service-level objectives for API availability, MCP tool latency, event processing lag, reconciliation completion and recovery objectives.
- Use health/readiness/liveness probes, bounded queues, backpressure, circuit breakers, bulkheads and graceful degradation.
- Multi-provider failover is capability-aware: do not assume two clouds have identical APIs, semantics, data residency or networking.
- Keep backups encrypted, isolated and immutable where supported; regularly test restoration, not just backup creation.
- Define RPO/RTO per data class and service; document regional failure, provider outage, credential compromise and event-bus outage runbooks.
- Preserve audit continuity during outages using a durable local spool or fail-closed behavior for security-sensitive operations.

## 17. Deployment and environment topology

Use the same artifact and configuration contract across local, development, staging and production, with environment-specific policy and secret injection.

- Local: containerized dependencies or lightweight local services; stdio MCP for developer tooling.
- Development/staging: isolated tenant/project credentials, synthetic data, remote Streamable HTTP MCP, CI deployment and integration tests.
- Production: private service networking, TLS, workload identity, hardened runtime, secret manager, policy enforcement, backups, monitoring and approval gates.
- Prefer portable OCI images and documented Kubernetes/VM deployment options; avoid making any one cloud provider mandatory.
- Provide an offline or degraded operating mode only where the security and data-consistency model is explicit.

## 18. Security threat model and control mapping

Threats include malicious or compromised MCP clients, confused-deputy access, cross-tenant data leakage, prompt injection in telemetry, credential exfiltration, replay, supply-chain compromise, provider API abuse, destructive automation and compromised build/deployment pipelines.

Controls include strong user and workload identity, tenant-aware authorization on every resource access, tool-level scopes, short-lived credentials, secret redaction, request signing where appropriate, replay/idempotency protection, immutable audit, approval separation of duties, network egress restrictions, dependency pinning, SBOM, signed artifacts, CI secret scanning and incident response exercises.

Security design should be mapped to relevant controls from NIST CSF 2.0, ISO/IEC 27001 and OWASP guidance as implementation evidence is produced. This mapping is not a claim of certification or compliance.

## 19. Testing and release engineering

Required automated gates:
- Rust unit tests and property tests for contracts, policy evaluation and normalization.
- MCP protocol conformance and client interoperability tests for every supported transport.
- Provider contract tests with mocked responses plus sandbox integration tests where available.
- Authorization matrix tests covering tenant/project/environment boundaries and denied operations.
- Prompt-injection and untrusted-provider-content tests.
- Secret redaction, output filtering, pagination, rate-limit, timeout and retry tests.
- Failure injection for provider outage, partial failure, duplicate events and workflow restart.
- Migration, backup/restore and disaster-recovery exercises.
- Dependency, license, SAST, secret, container and SBOM checks in CI.

Release only when required gates pass. Record build provenance, dependency lockfiles, artifact digest, migration version and rollback procedure.

## 20. Repository governance and implementation order

Suggested repository layout as the implementation grows:

```text
mcorecloud/
  AGENTS.md
  README.md
  docs/
    architecture/
    adr/
    security/
    operations/
    runbooks/
  crates/
    mcore-contracts/
    mcore-mcp-gateway/
    mcore-policy/
    mcore-control-plane/
    mcore-workflow/
    mcore-observability-core/
    providers/
      rollbar/
      opentelemetry/
      prometheus/
      cloud/
      virtualization/
      networking/
      storage/
  apps/
    web-console/
    api-bff/
  migrations/
  deploy/
    containers/
    kubernetes/
    vm/
  tests/
    contract/
    integration/
    security/
  .github/workflows/
```

Implementation sequence: architecture/ADRs and contracts; identity, policy and audit; read-only MCP gateway; observability vertical slice with Rollbar and OpenTelemetry adapters in parallel; inventory and cloud provider read-only adapters; desired-state planning; approval-gated mutations; resilience, cost intelligence and multi-cloud orchestration.

Keep each architectural decision in a separate ADR. Do not overwrite historical security matrices or prior decisions; supersede them with a new version and explicit rationale. Keep README navigation and generated table of contents synchronized as the document set grows.

## 21. Open decisions before implementation

The architecture deliberately does not invent the user's purchased tool identity, provider account, cloud credentials, target runtime, or production topology. Before implementing provider-specific integrations, confirm the exact second tool/repository and its API/SDK, then verify supported MCP transport and licensing from its official documentation. Also select initial target providers and deployment environment based on available accounts and hardware.

**Current status:** This PR documents the complete target architecture and implementation gates. It does not create runtime services, connect external provider accounts, deploy infrastructure, or prove production readiness.