# Gemini Live API Integration for MCore Cloud and ShorbornoAI

**ID:** MCORE-INT-GEMINI-LIVE-001 | **Revision:** 1.0.0 | **Status:** Architecture proposal | **Reviewed:** 2026-12-23

## Dynamic contents
- [Decision](#decision)
- [Upstream references](#upstream-references)
- [Target architecture](#target-architecture)
- [Provider contract](#provider-contract)
- [Security and privacy](#security-and-privacy)
- [Multilingual evaluation](#multilingual-evaluation)
- [MCP tool governance](#mcp-tool-governance)
- [Acceptance gates](#acceptance-gates)

## Decision
Use Gemini Live as one replaceable real-time provider for ShorbornoAI Voice/Chat and the MCore tutor. Evaluate Live Interactions with native WebRTC as the preferred browser transport. Keep legacy WebSocket support as a separately tested compatibility adapter. Google examples are technical references, not a complete MCore platform or production-ready drop-in.

## Upstream references
- Examples: https://github.com/google-gemini/gemini-live-api-examples
- Preferred browser starter: https://github.com/google-gemini/gemini-live-api-examples/tree/main/gemini-live-ephemeral-tokens-webrtc
- Live Interactions: https://aistudio.google.com/docs/live-api/live-interactions
- Duplex guide and limitations: https://aistudio.google.com/docs/live-api/duplex
- Supported languages: https://ai.google.dev/gemini-api/docs/live-guide#supported-languages
- Live API guide: https://ai.google.dev/gemini-api/docs/live-guide
- Live tools: https://ai.google.dev/gemini-api/docs/live-tools
- ADK streaming: https://google.github.io/adk-docs/streaming/
- LiveKit Gemini: https://docs.livekit.io/agents/models/realtime/plugins/gemini/

The upstream README currently describes WebRTC Live Interactions, ephemeral tokens, streaming audio/video, transcripts, barge-in and asynchronous function calls. It claims 70+ languages for gemini-live-1; duplex is English-optimized and language performance can vary. Recheck model names, pricing, quotas, SDK and API versions before each release.

## Target architecture

```text
Browser / Mobile Client
  | HTTPS control + WebRTC media
MCore Realtime Gateway (Rust)
  | identity / tenant / consent / quota / policy / audit
Provider-neutral Realtime Contract
  | capability-declared provider adapter
Gemini Live Adapter (isolated TypeScript/Node SDK boundary)
  | server-side master key; short-lived scoped credential only
Google Gemini Live API

Parallel governed services: MCP Gateway | ShorbornoAI Memory | SAEF
OpenTelemetry | Cost ledger | Audit evidence | Safety policy
```

MCore owns identity, consent, policy, session orchestration, tool authorization, audit, evaluation and UI. The provider adapter must not leak Gemini-specific types into domain APIs. Keep GCM as a separately versioned control-plane project and MCP transport independent from media transport.

## Provider contract
Define versioned operations: capabilities, create_session, issue_ephemeral_access, close_session, usage_snapshot and health. Normalize provider events into MCore session-ready, transcript-delta, audio-output, interruption, tool-request, usage-update, reconnect-required, session-ended and provider-error events. Preserve raw provider payloads only when necessary, access-controlled and retention-limited.

## Security and privacy
1. Authenticate with MCore identity; bind tenant, user, device and purpose.
2. Obtain explicit microphone/camera/screen permissions and show visible capture state and stop controls.
3. Enforce model allow-list, region, quota, concurrency, duration and spend policy.
4. Create provider sessions server-side; prefer store:false where supported and verify exact semantics.
5. Mint short-lived interaction-scoped credentials. Never expose or log master API keys or ephemeral token values.
6. Use strict origin allow-list, TLS, CSRF protection, schema validation, rate limits, replay protection and tenant isolation.
7. Stop media tracks and close sessions cleanly; reconcile usage and invalidate session metadata.
8. Do not store raw media by default. Redact sensitive transcripts from telemetry.
9. Do not enable always-on capture by default. Explicitly disclose bystander capture risks and obtain legally required consent.

## Multilingual evaluation
Evaluate Bangla, Banglish and English independently, including code-switching, regional accents, names, technical vocabulary, noisy environments and interruption. Measure speech recognition, response relevance, pronunciation, latency, turn-taking and safety. Do not infer equal quality from a broad language-support claim. Use one frontend i18n system; keep internal APIs, logs and engineering docs in English. Provide captions, keyboard access and text fallback.

## MCP tool governance
Treat model tool calls as untrusted requests, not authorization. Map names to a fixed allow-list, validate typed arguments, enforce tenant/resource scope, default to read-only, require explicit approval for consequential mutations, use idempotency keys and deadlines, and record policy/approval/result evidence. Block arbitrary shell, unrestricted URL fetch, credential access and unrestricted database tools.

## Acceptance gates
- No master provider key in browser bundle, source maps, logs or responses.
- Token expiry, scope, replay and cross-tenant isolation tested.
- Consent, mute, camera stop, screen stop, hang-up and mobile disconnect tested.
- Bangla/Banglish/English benchmark results documented with dataset provenance.
- Unknown tools and unauthorized mutations rejected.
- Session, concurrency and spend limits enforced.
- Reconnection cannot duplicate tool actions.
- Privacy-safe audit evidence, SBOM, dependency/license review and pinned upstream commit recorded.
- Staging, rollback and production approval evidence required before launch.

This is an architecture and implementation guide. It does not claim that a Gemini adapter, production gateway, live MCP service or deployment already exists.
