# Gemini Live Adapter — Deployment and Operations Runbook

**ID:** MCORE-OPS-GEMINI-LIVE-001 | **Revision:** 1.0.0 | **Status:** Deployment design | **Reviewed:** 2026-12-23

## Contents
- [Scope](#scope)
- [Environment model](#environment-model)
- [Configuration](#configuration)
- [Release procedure](#release-procedure)
- [Network and runtime](#network-and-runtime)
- [Observability and incidents](#observability-and-incidents)
- [Rollback](#rollback)
- [Go-live checklist](#go-live-checklist)

## Scope
This runbook specifies a future MCore Gemini Live adapter and Rust gateway deployment. It does not configure the user's Google project, DNS, cloud resources or production credentials.

## Environment model
| Environment | Purpose | Data |
|---|---|---|
| Local | Development and mocks | Synthetic only |
| CI | Contract/security/regression tests | Synthetic fixtures |
| Staging | End-to-end validation | Approved test accounts |
| Production | Customer sessions | Minimized data and explicit consent |

Build once, test the immutable artifact, sign/attest it, and promote the same image digest.

## Configuration
Use runtime secret-manager injection for GEMINI_API_KEY. Other settings should include pinned API version, model allow-list, allowed origins, session duration/concurrency/spend ceilings, and OTLP endpoint. Never commit real values, private keys or .env files. Never put credentials in image layers, source maps or CI logs. Rotate and revoke keys on suspected exposure.

## Release procedure
1. Pin Rust toolchain, Node runtime and lockfiles.
2. Pin a reviewed @google/genai version compatible with the selected Live API.
3. Run formatting, lint, unit, integration, contract and browser tests.
4. Run dependency/license checks, secret scanning, SAST, SBOM and container scanning.
5. Build minimal OCI image with non-root runtime and provenance.
6. Deploy staging; validate privacy, mobile connectivity, multilingual behavior and cost.
7. Require human approval and change record for production promotion.
8. Verify health, synthetic session, usage metering and rollback readiness.

## Network and runtime
Use HTTPS for control APIs and WebRTC-compatible media connectivity. Validate ICE/STUN/TURN behavior on mobile networks, restrictive enterprise networks and Bangladesh ISP/NAT paths. Do not assume UDP always works. If TURN is needed, deploy it separately with access controls and monitoring. Apply request limits, timeouts, graceful shutdown and session cleanup. Do not allow clients to supply arbitrary provider URLs.

## Observability and incidents
Measure session creation latency/failures, credential mint failures (never values), connection/reconnect rates, first-audio latency, interruptions, duration, provider errors, usage/cost, quota denials and tool authorization outcomes. Use pseudonymous session IDs and redact transcript/media by default. For key leakage: revoke, rotate, invalidate sessions, inspect sanitized logs and preserve evidence. For provider outage: disable adapter via feature flag and use approved text/alternate-provider fallback.

## Rollback
Return to the last known-good signed image digest and adapter contract. Disable new capabilities with feature flags. Do not roll back schemas without compatibility testing. Verify clients can terminate sessions cleanly.

## Go-live checklist
- [ ] Architecture/threat model and privacy/consent copy approved.
- [ ] Model/API version, pricing and quotas revalidated.
- [ ] Secret manager, rotation and token lifecycle tested.
- [ ] Tenant isolation, replay, rate and spend limits tested.
- [ ] Mobile WebRTC/TURN matrix passed.
- [ ] Bangla/Banglish/English benchmark signed off.
- [ ] MCP allow-list and mutation approval tested.
- [ ] SBOM, signatures, scans and provenance archived.
- [ ] SLOs, alerts, on-call and rollback rehearsed.
- [ ] Explicit production approval recorded.

No production launch until mandatory items have evidence and an accountable approver.
