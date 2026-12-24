# Deployment and Repository Guide

Suggested isolated path: `docs/ais-du-universal-prompt-intelligence/` in `aminul-du/mcorecloud`. This keeps AIS-DU separate from cloud control-plane implementation while allowing cross-links. Never commit secrets or private user data.

Layout: README, CHANGELOG, 00-governance, 01-core-framework, 02-prompt-library, 03-architecture, 04-deployment, 05-integrity, 06-roadmap, SHA256SUMS.

Branch: `feat/ais-du-prompt-engineering-library`. Review into default branch via PR. Tag: `ais-du-upei-vMAJOR.MINOR.PATCH`.

CI: secret scanning; metadata and Markdown validation; SHA-256 verification; prompt fixtures; evaluation tests. Publish only after review.

Modes:
- Library-only: Markdown in AIS-RESURCH and Git.
- Internal service: read/search API and review UI behind MCore identity controls.
- Agentic service: add orchestrator/adapters only after policy, audit, budget, and approval gates.

Default agents to read-only. No broad write permissions.
