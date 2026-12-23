# MCore Cloud + GCM + MCP — Integrated Build Architecture

Status: Architecture decision and implementation plan; not a production deployment claim.
Application repository: aminul-du/mcorecloud
GCM reference repository: aminul-du/MCoreCloud-Unified-Kernel
MCP endpoint identity: mcp.mcoreai.cloud
Baseline: 2026-12-22

## 1. Architecture decision

MCore Cloud is the Git-native application delivery and operations control plane. MCore GCM (Golden Control Plane) is the provider-neutral infrastructure management domain. MCP is the governed protocol boundary through which approved clients and agents access narrowly scoped capabilities.

These are related but separate trust and release boundaries:

- MCore Cloud owns project lifecycle: Git integration, source/infra change proposals, isolated build/test, preview, approval, deployment orchestration, health verification and application operations.
- MCore GCM owns infrastructure inventory and infrastructure-level policy/orchestration abstractions across private virtualization, public cloud, bare metal and edge.
- MCP at mcp.mcoreai.cloud is a separately deployed integration surface: client authentication, tool discovery, tenant/capability policy, audit and routing to approved MCore services. It is not the UI, cloud provider, build worker or database.
- Provider adapters are isolated and replaceable. Provider APIs never define the canonical MCore domain model.
- Observability adapters (OpenTelemetry, Rollbar and future providers) remain separate from compute, storage, networking and deployment adapters.

The GCM repository remains the source of truth for its own versioned architecture and implementation. This repository records the integration contract; it must not fork or overwrite GCM's locked history.

## 2. System context

```mermaid
flowchart TB
  U[Customer / Developer / Operator] --> UI[Web Console]
  UI --> BFF[Web BFF and Public API]
  BFF --> APP[MCore Cloud Application Control Plane]
  APP <--> GIT[User-owned Git Repositories]
  APP --> BUILD[Ephemeral Isolated Build/Test Workers]
  APP --> MCP[MCP Gateway: mcp.mcoreai.cloud]
  MCP <--> IAM[Identity, Tenant, RBAC/ABAC, Policy, Approval, Audit]
  MCP --> GCM[MCore GCM Infrastructure Control Plane]
  MCP --> DEPLOY[Deployment Adapters]
  MCP --> OBS[Observability Adapters]
  GCM --> INFRA[Ganeti / Proxmox / OpenStack / AWS / GCP / Azure / Edge]
  DEPLOY --> INFRA
  OBS --> TEL[Telemetry, Events and Evidence Store]
  BUILD --> TEL
  APP --> TEL
```

This is the target architecture, not a claim that every component is currently implemented or connected.

## 3. Trust boundaries

1. Browser: user-scoped sessions only. Never ship provider credentials, GitHub installation secrets, signing keys or API keys to frontend code.
2. MCP: authenticated, tenant-scoped Streamable HTTP for remote clients; stdio for local development. Do not introduce legacy HTTP+SSE. Pin protocol revision and Rust rmcp version with compatibility tests.
3. Service: MCP routes to explicit service APIs. No arbitrary shell, unrestricted SQL, generic proxying or unrestricted provider SDK access.
4. Build: untrusted repository code runs only in short-lived isolated workers with CPU, memory, disk, network egress and time limits. Use short-lived scoped credentials only when essential.
5. Provider: each adapter has separate identity/credential scope, capability manifest, timeout/retry policy and contract tests.
6. Tenant: resources, workflows, events, secret references and audit queries are tenant-scoped and authorized server-side.
7. Production: deployment, DNS, networking, billing-impacting and destructive changes require a reviewed plan and explicit approval. AI-generated plans cannot self-approve.

## 4. MCore Cloud application lifecycle

1. User creates a project from a description or connects a user-owned Git repository.
2. MCore proposes changes on a feature branch; never writes directly to protected main or changes repository visibility automatically.
3. Source and infrastructure definitions are validated, scanned and tested in an isolated worker.
4. MCore produces a preview: changed files, build evidence, security findings, provider/region options, cost estimate where available and known limitations.
5. User approves the exact plan and target environment.
6. A deployment adapter executes only approved, capability-supported actions with idempotency keys.
7. MCore verifies deployment state, health, TLS, DNS and telemetry, then reconciles actual state with desired state.
8. Rollback/recovery is a separately governed workflow with explicit scope and tested recovery evidence.

Private source repositories are the default. Public application hosting does not imply public source. Repository visibility changes are never automatic.

## 5. GCM domain and provider-neutral model

Initial provider roadmap:
1. Ganeti KVM — first reference adapter, read-only discovery first.
2. Proxmox VE.
3. OpenStack.
4. AWS.
5. Google Cloud.
6. Microsoft Azure.

Normalized resource types include ComputeInstance, ComputeCluster, VirtualNetwork, StorageVolume, FirewallPolicy, BackupJob, Deployment, ProviderAccount and ProviderCapability. Preserve provider-specific extensions and raw status. Report unsupported capabilities explicitly; never assume feature parity.

GCM v1.0 is read-only first. No production writes, automated failover, migration, tunnel changes or production cutover are enabled by architecture documentation alone. Every future mutation requires fresh-state validation, policy evaluation, explicit approval, idempotency, audit and post-action reconciliation. Predictions are advisory only.

## 6. MCP service contract

The MCP gateway is a protocol and policy boundary, not a business-logic dumping ground. Initial read-only tool families:

- mcore.projects.* — project and repository metadata.
- mcore.builds.* — build status and immutable evidence.
- mcore.deployments.preview — plan generation only.
- mcore.deployments.status — deployment state and health evidence.
- gcm.providers.list and gcm.capabilities.list — provider/capability discovery.
- gcm.inventory.search and gcm.resources.get — tenant-scoped read-only inventory.
- observability.providers.list and observability.events.search — telemetry discovery and read-only query.

Write-capable tools are introduced only after policy checks, approval bound to an immutable plan digest, idempotency, audit and reconciliation exist. Tool names and JSON schemas are versioned contracts; breaking changes require a new version.

Every invocation enforces authenticated principal, tenant, scopes, resource authorization, input schema, capability availability, rate/size limits, timeout, audit correlation ID and safe error redaction.

## 7. Suggested repository layout

```text
mcorecloud/
  crates/
    mcore-api/                  # Existing HTTP starter
    mcore-domain/               # Project, plan, deployment and tenant types
    mcore-policy/               # Authorization and approval contracts
    mcore-mcp-contracts/        # Versioned MCP DTOs and schemas
    mcore-mcp-gateway/          # MCP transport, auth integration and routing
    mcore-workflow/             # Durable idempotent workflow orchestration
    mcore-build-orchestrator/   # Isolated worker lifecycle
    mcore-provider-contracts/   # Capability descriptors and adapter traits
    mcore-provider-github/      # GitHub source and PR integration
    mcore-provider-cloudflare/  # DNS/CDN/edge adapter
    mcore-provider-netlify/    # Web hosting adapter
    mcore-provider-gcm/         # Authenticated GCM API client; no GCM fork
    mcore-observability-core/   # Normalized telemetry and incident contracts
    mcore-provider-otel/        # OpenTelemetry adapter
    mcore-provider-rollbar/    # Optional Rollbar adapter
  apps/
    web-console/                # UI and BFF client
  workers/
    build-worker/               # Ephemeral sandboxed worker image
  deploy/
    compose/                    # Local-only profile
    oci/                        # OCI deployment assets
  docs/
    architecture/
    adr/
    security/
    operations/
    api/
```

Start as a modular monolith with strong crate boundaries and isolated workers. Split services only when scaling, trust isolation or independent release cadence justifies it. Rust is the default for core services; Python is secondary for justified AI/data workflows.

## 8. Data, events and observability

- PostgreSQL: transactional system of record for tenants, projects, resource metadata, policy references, workflow state and audit references.
- PostgreSQL + pgvector: optional semantic retrieval; vector search never replaces authorization.
- NATS JetStream: candidate durable event backbone.
- Object storage: build artifacts, SBOMs, evidence bundles and backup artifacts with retention controls.
- OpenTelemetry: standard instrumentation for traces, metrics and logs.
- Rollbar: optional application-error provider, never the only telemetry or audit store.
- Audit records, security events, operational telemetry and model-evaluation evidence have distinct access and retention policies.

## 9. Security baseline

- Zero trust, deny by default, least privilege and short-lived credentials.
- No secrets or production data in Git, prompts, build logs or generated docs.
- Signed build provenance, SBOM, dependency and image scanning.
- Reproducible locked builds; OCI images; non-root runtime; read-only filesystem where practical.
- Debian 13.8 userspace target. Containers share the host kernel; validate host-kernel compatibility and amd64/arm64 builds separately.
- Explicit egress policy and metadata-service protections for build workers.
- Per-tenant/per-provider secret scopes and log/error redaction.
- Policy-as-code, human approval for high-impact operations, tamper-evident audit and recovery drills.
- Provider and repository content is untrusted input, never system instruction.

## 10. Delivery phases and acceptance evidence

| Phase | Deliverable | Acceptance evidence |
|---|---|---|
| 0 | Governance, ADRs, repo baseline, threat model | Reviewed architecture, locked contracts, CI |
| 1 | Rust API, tenant/project model, GitHub read-only integration | Unit/integration tests, auth and tenant-isolation tests |
| 2 | MCP gateway skeleton and read-only tools | MCP initialize/list/call conformance, auth/schema tests |
| 3 | Isolated build/test vertical slice | Sandbox tests, resource limits, SBOM and provenance |
| 4 | Preview and approval-bound deployment plan | Immutable plan digest, approval binding, dry-run evidence |
| 5 | First non-production deployment adapter | Preview, deploy, health and rollback test |
| 6 | GCM read-only integration | Ganeti inventory contract tests, stale-data and unsupported-state tests |
| 7 | Additional providers and operations | Adapter conformance, failure isolation and DR evidence |
| 8 | Production acceptance | Security review, SLOs, backup/restore, incident and canary evidence |

## 11. Required architecture decisions

- Git is source of truth; protected main and feature-branch/PR workflow.
- MCP gateway is isolated from application and GCM business logic.
- Provider-neutral capability contracts and adapter isolation.
- Read-only-first infrastructure operations; mutations require explicit approval.
- Isolated ephemeral build workers and egress restrictions.
- Private source by default; hosting visibility independent from source visibility.
- PostgreSQL system of record; event and telemetry separation.
- GCM remains separately versioned and integrates through authenticated APIs.

## 12. Current implementation truth

The repository baseline contains a minimal Rust HTTP starter, OCI/Debian container definition, hardened local Compose profile, CI workflow and architecture documentation on the feature branch. This is a foundation only.

This document does not claim that the remote MCP endpoint is reachable, authenticated or deployed; that GCM is connected; or that production provider adapters, tenant IAM, persistent workflows, isolated build workers, billing, deployment automation or production observability are implemented. Mark a capability implemented only after code, tests and operational evidence exist.

## 13. Source-of-truth references

- MCore Cloud application repository: https://github.com/aminul-du/mcorecloud
- MCore GCM architecture repository: https://github.com/aminul-du/MCoreCloud-Unified-Kernel
- MCP endpoint hostname: mcp.mcoreai.cloud (target identity; runtime status not verified)
- Remote transport: Streamable HTTP; local development: stdio; no legacy HTTP+SSE.
