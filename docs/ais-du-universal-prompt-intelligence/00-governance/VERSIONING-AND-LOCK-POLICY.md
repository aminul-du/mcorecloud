# Versioning and Lock Policy

Use semantic versions MAJOR.MINOR.PATCH. MAJOR = incompatible governance/framework change; MINOR = backward-compatible capability; PATCH = correction or clarification.

States: DRAFT, REVIEW, APPROVED, LOCKED, DEPRECATED.

A LOCKED release is immutable. Never edit it in place. Create a new version, preserve the old snapshot, update CHANGELOG, and regenerate SHA256SUMS. Record timestamp, document ID, old/new version, owner, rationale, reviewer, validation, and digest changes.

The approved Git tag plus SHA-256 manifest identifies a release snapshot. Replicas are valid only when content and digest match.
