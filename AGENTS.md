# MCore Cloud — Agent and contributor rules

## Mission
Build a vendor-neutral, Git-native, multi-cloud application delivery and operations control plane. GitHub is the source of truth for code and infrastructure definitions. MCP is the governed integration boundary. Cloud providers are replaceable adapters.

## Non-negotiable rules
- Preserve Git history. Never force-push, rewrite history, or commit directly to `main` as an automation shortcut.
- Work on a feature branch and submit a pull request with evidence.
- Rust is the default for core services. Python is secondary for AI/data workflows when justified.
- Keep provider APIs behind versioned, capability-declared adapter contracts.
- Separate hosting/deployment adapters from observability adapters. Rollbar is optional; OpenTelemetry is the vendor-neutral telemetry contract.
- Default source repositories to private. Public application hosting does not imply public source code.
- Never commit credentials, `.env` files, private keys, provider state, or production data.
- MCP tools must be least-privilege, schema-validated, tenant-scoped, auditable, and read-only by default. Mutations require explicit policy and approval.
- Never expose unrestricted shell execution to an AI agent or MCP client.
- Build and test untrusted source in isolated, ephemeral workers.
- Record exact test/build outcomes. Do not claim deployment or production readiness without evidence.

## Runtime and portability baseline
- Container userspace target: Debian 13 (Trixie), point-release baseline 13.8 as of 2026-12-22.
- Containers share the host kernel. Host OS/kernel lifecycle is managed separately; validate Linux 6.12 LTS compatibility and test on amd64 and arm64.
- Prefer OCI images, explicit health checks, non-root runtime, reproducible builds, SBOM and image scanning.
- Do not hardcode one cloud provider, region, registry, or secret manager into core contracts.

## Required change workflow
1. Inspect the existing tree and relevant docs before editing.
2. Update architecture/ADR and implementation together when contracts change.
3. Run formatting, tests, lint/security checks available in the environment.
4. Update README and local quickstart when developer workflows change.
5. Summarize changed files, commit/PR references, tests actually run, and known gaps.
