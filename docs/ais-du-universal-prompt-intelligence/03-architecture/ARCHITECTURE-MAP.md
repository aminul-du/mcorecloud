# Architecture Map

```mermaid
flowchart TB
 U[AIS / MCore Users] --> UI[Prompt Library UI / CLI]
 UI --> CORE[Universal Prompt Intelligence Core]
 CORE --> POL[Policy and Context Resolver]
 POL --> PLAN[Task Planner / Agent Orchestrator]
 PLAN --> EVAL[Evaluation and Quality Gates]
 EVAL --> APPROVE{Human Approval?}
 APPROVE --> ADAPT[Provider Adapter Layer]
 ADAPT --> MODEL[Model Providers]
 ADAPT --> TOOLS[Research / MCP / GitHub / CI]
 ADAPT --> DRIVE[Google Drive Sync Adapter]
 CORE <--> KB[Canonical Markdown + Metadata]
 KB --> GIT[Git Repository / PR Review]
 GIT --> TAG[Immutable Release Tag]
 TAG --> HASH[SHA-256 Manifest]
 HASH --> REPL[Library and Drive Replicas]
 POL --> TRUST[Identity / Least Privilege / Secret Redaction]
 PLAN --> AUDIT[Audit / Provenance]
 EVAL --> OBS[OpenTelemetry / Cost / Quality]
 TRUST --> AUDIT
 OBS --> AUDIT
```

## Release sequence
```mermaid
sequenceDiagram
 participant A as Author
 participant G as Git branch
 participant R as Review and CI
 participant T as Tag and SHA256
 participant L as AIS-RESURCH
 participant D as Google Drive
 A->>G: Edit Markdown and changelog
 G->>R: Pull request
 R->>R: Validate links, metadata, tests, secrets
 R->>T: Approve immutable snapshot
 T->>L: Replicate exact files
 T->>D: Sync exact snapshot when connected
 L-->>T: Verify digest
 D-->>T: Verify digest when connected
```

Drive synchronization is a target capability, not active until authenticated sync and digest verification succeed.
