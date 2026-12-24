# Integrity, Provenance, and Synchronization

Each release is identified by Git tag, commit SHA, version, and SHA-256 manifest. A replica is valid only when its digest matches.

Generate manifest from the library root:
```bash
find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
sha256sum -c SHA256SUMS
```

Replicas: ChatGPT Library (working copy), GitHub (reviewed source/history), Google Drive (user-accessible replica after authenticated connection), optional offline archive.

Sync protocol: select approved tag; export exact tree; upload unchanged; recompute destination hashes; record timestamp, target, tag, file count, result; quarantine mismatches and resync.

Drive target: Google Drive/AIS-RESURCH/09-AIS-DU-UNIVERSAL-PROMPT-ENGINEERING/. Drive connection is not confirmed in this session; no upload is claimed.
