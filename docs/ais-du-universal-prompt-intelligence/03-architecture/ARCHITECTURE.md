# Reference Architecture

Layers:
1. Experience: responsive prompt UI, CLI, review console, search.
2. Intelligence core: templates, context assembler, policy resolver, planner, evaluator.
3. Orchestration: provider-neutral agent runtime, tool registry, workflow state, approval gates.
4. Adapters: model providers, research/search, MCP, GitHub, Google Drive, local files, CI/CD.
5. Knowledge: canonical Markdown, metadata index, evaluation datasets, evidence registry, history.
6. Trust: identity, least privilege, secret redaction, provenance, audit, integrity, rollback.
7. Operations: telemetry, cost controls, health checks, backup, release automation.

Design decisions: Markdown is portable authoring format; Git is review/release mechanism; Drive is a synchronized replica, not a separate authority; adapters isolate vendor APIs; default execution is read-only; write actions require scoped authorization and confirmation.

Suggested replaceable stack: Rust-first services; Python evaluation utilities; PostgreSQL metadata; optional vector index; NATS only when needed; OpenTelemetry; responsive UI with one i18n layer; OCI containers.
