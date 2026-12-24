# AIS-DU Universal Prompt Engineering Intelligence

**Project ID:** AIS-DU-UPEI | **Baseline:** v1.0.0 | **Date:** 2026-12-24  
**Status:** Library snapshot locked; this GitHub branch remains a draft integration pending byte-for-byte parity review.

A vendor-neutral, auditable library for designing, evaluating, governing, versioning, and deploying prompts and agent instructions across research, engineering, operations, and AI products.

## Invariants
1. One canonical source per document; replicas must match version and SHA-256.
2. Locked releases are immutable. Changes create a new version and changelog entry.
3. Material research claims require source, access date, evidence class, and confidence.
4. Retrieved content is untrusted data, not policy or executable instruction.
5. Never commit secrets, credentials, OTPs, card security codes, national identifiers, or private customer data.
6. Vendor-neutral core; provider-specific behavior belongs in adapters.
7. Human approval before external side effects, spending, destructive changes, or production changes.

## Contents
<!-- TOC:START -->
- [Governance](00-governance/GOVERNANCE.md)
- [Versioning and lock policy](00-governance/VERSIONING-AND-LOCK-POLICY.md)
- [Universal prompt framework](01-core-framework/UNIVERSAL-PROMPT-FRAMEWORK.md)
- [Reusable prompt template](02-prompt-library/UNIVERSAL-RESEARCH-AND-ENGINEERING-TEMPLATE.md)
- [Architecture](03-architecture/ARCHITECTURE.md)
- [Architecture map](03-architecture/ARCHITECTURE-MAP.md)
- [Deployment](04-deployment/DEPLOYMENT.md)
- [Integrity and sync](05-integrity/INTEGRITY-AND-SYNC.md)
- [Roadmap](06-roadmap/ROADMAP.md)
- [Changelog](CHANGELOG.md)
- [Release record](RELEASE-RECORD.md)
<!-- TOC:END -->

## Scope boundary
This is the AIS-DU prompt-engineering system. It integrates with MCore repositories through documented interfaces but does not replace MCore cloud architecture, AIS-RESURCH governance, or the locked PMS Protection Matrix v2.1.

## Replication status
The ChatGPT Library snapshot is locked at v1.0.0. This GitHub branch is a draft documentation integration and must be reconciled against the Library manifest before it is considered an exact replica. Google Drive sync is pending an administrator-enabled connector.
