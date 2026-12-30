# Multi-Cloud Compliance-as-Code & Automated Evidence Proof Pack

[![01 - Multi-Cloud OPA Policy Gate](https://github.com/sysad-akinwale/multicloud-compliance-proof-pack/actions/workflows/01-pr-policy-gate.yml/badge.svg)](https://github.com/sysad-akinwale/multicloud-compliance-proof-pack/actions/workflows/01-pr-policy-gate.yml)
[![02 - Cryptographic Audit Evidence Pipeline](https://github.com/sysad-akinwale/multicloud-compliance-proof-pack/actions/workflows/02-evidence-attestation.yml/badge.svg)](https://github.com/sysad-akinwale/multicloud-compliance-proof-pack/actions/workflows/02-evidence-attestation.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

A production-grade **GRC Engineering** control plane demonstrating deterministic Policy-as-Code enforcement, cryptographically signed immutable audit evidence, and human-approved drift remediation across **AWS, Azure, and Google Cloud**.

---

## 1. Architecture

```mermaid
flowchart LR
    subgraph Dev["Developer Workflow"]
        PR[Pull Request:<br/>infra/ • policies/ • scripts/]
    end

    subgraph CI["GitHub Actions Control Plane (OIDC Zero-Trust)"]
        TEST[OPA Unit Tests<br/>Rego v1 • 10 Specs]
        TF[Terraform Validate & Plan<br/>AWS Offline • Azure/GCP OIDC]
        OPA[Conftest / OPA Gate<br/>--all-namespaces • SHA-256 Verified]
        BUNDLER[Evidence Bundler<br/>Plan + Policy SHA-256]
        COSIGN[Sigstore Cosign<br/>Keyless OIDC Signing]
    end

    subgraph Audit["Immutable Evidence Vault"]
        ART[(GitHub Artifact<br/>90-Day Signed Bundle)]
        WORM[(AWS S3 Object Lock<br/>Compliance Mode • 7-Yr WORM)]
    end

    subgraph Drift["Continuous Assurance Loop"]
        SCAN[Drift Scan<br/>Exit Code 2 + Plan Artifact]
        HITL{production-remediation<br/>Required Reviewers}
        APPLY[terraform apply<br/>Exact Approved Plan]
    end

    PR --> TEST --> TF --> OPA
    OPA -- "Fail (Block Merge + PR Comment)" --> PR
    OPA -- "Pass (Merge to main)" --> BUNDLER --> COSIGN
    COSIGN --> ART
    COSIGN -. "ENABLE_S3_WORM_UPLOAD=true" .-> WORM
    SCAN -- "Drift Detected" --> HITL -- "Approved" --> APPLY
```

---

## 2. Engineering Design Principles

1. **Deterministic Pre-Merge Enforcement:** Evaluates compiled `tfplan.json` against unit-tested **Rego v1** rules (`create` and `update` actions) via checksum-verified Conftest (`--all-namespaces`).
2. **Cryptographic Non-Repudiation:** `scripts/bundle_evidence.py` derives pass/fail status strictly from Conftest output, hashes both `tfplan.json` and every evaluated `.rego` file, and signs the bundle with **Sigstore Cosign (keyless OIDC)** — zero long-lived signing keys.
3. **Zero Static Cloud Keys:** Uses OIDC federation for live cloud runs. Azure/GCP live `terraform plan` and S3 Object Lock archival are transparently gated behind repository variables rather than silently skipped or faked.
4. **Operational Safety (HITL):** Drift remediation separates detection from state mutation, uploads `remediate.tfplan` as an artifact, and executes that exact plan only after `production-remediation` reviewer approval.

---

## 3. Control-to-Code Summary

See [`docs/control-matrix.md`](./docs/control-matrix.md) for the full mapping across **SOC 2 Type II**, **NIST SP 800-53 Rev. 5**, **NIST SP 800-171 Rev. 2**, and **PCI DSS v4.0.1**.

| Cloud | Core Rule | Policy | Unit Tests |
| :--- | :--- | :--- | :--- |
| **AWS** | Enforce `aws:kms` SSE on S3 encryption configs | [`s3_encryption.rego`](./policies/aws/s3_encryption.rego) | [`s3_encryption_test.rego`](./policies/tests/s3_encryption_test.rego) |
| **Azure** | Enforce `TLS1_2` or `TLS1_3` on Storage Accounts | [`storage_tls.rego`](./policies/azure/storage_tls.rego) | [`storage_tls_test.rego`](./policies/tests/storage_tls_test.rego) |
| **GCP** | Enforce Uniform Bucket-Level Access on GCS | [`gcs_uniform_access.rego`](./policies/gcp/gcs_uniform_access.rego) | [`gcs_uniform_access_test.rego`](./policies/tests/gcs_uniform_access_test.rego) |

---

## 4. Architectural Decision Records (ADRs)

* **[ADR 001: Unified OPA Gates Over Cloud-Native Policy Engines](./docs/adr/001-opa-over-cloud-native.md)**
* **[ADR 002: Keyless Cosign Attestation & WORM Object Lock](./docs/adr/002-cryptographic-signing.md)**
* **[ADR 003: Human-in-the-Loop Drift Remediation Gate](./docs/adr/003-hitl-remediation-gate.md)**

---

## 5. Independent Audit Verification

Download a signed evidence artifact from **Actions → 02 - Cryptographic Audit Evidence Pipeline**, then verify origin and payload integrity independently:

```bash
# 1. Verify keyless Sigstore Cosign signature & GitHub Actions workflow identity
cosign verify-blob \
  --bundle "evidence-aws-<commit-sha>.cosign.bundle" \
  --certificate-identity-regexp "^https://github\.com/sysad-akinwale/multicloud-compliance-proof-pack/\.github/workflows/02-evidence-attestation\.yml@refs/heads/main$" \
  --certificate-oidc-issuer "[https://token.actions.githubusercontent.com](https://token.actions.githubusercontent.com)" \
  "evidence-aws-<commit-sha>.json"

# 2. Independently recompute and compare payload_sha256
python3 -c '
import hashlib, json, sys
doc = json.load(open(sys.argv[1]))
canonical = json.dumps(doc["payload"], sort_keys=True, separators=(",", ":")).encode()
actual = hashlib.sha256(canonical).hexdigest()
expected = doc["payload_sha256"]
assert actual == expected, f"MISMATCH: {actual} != {expected}"
print("SHA-256 VERIFIED:", actual)
' "evidence-aws-<commit-sha>.json"
```

---

## 6. Local Verification

```bash
# Run all 10 Rego v1 unit tests
opa test policies/ -v

# Validate Terraform baselines offline across all three clouds
for cloud in aws azure gcp; do
  terraform -chdir="infra/${cloud}" init -backend=false
  terraform -chdir="infra/${cloud}" validate
done
```
