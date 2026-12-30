# Multi-Cloud Control-to-Code Traceability Matrix

Maps every implemented Policy-as-Code rule, CI/CD preventive gate, and cryptographic evidence control to **SOC 2 Type II**, **NIST SP 800-53 Rev. 5**, **NIST SP 800-171 Rev. 2**, and **PCI DSS v4.0.1**.

## 1. Preventive Infrastructure Controls (OPA / Rego v1)

| Control Domain | Cloud | Policy File | Unit Test | SOC 2 TSC | NIST 800-53 Rev. 5 | NIST 800-171 Rev. 2 | PCI DSS v4.0.1 | Enforcement |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Encryption at Rest (CMK)** | AWS | [`policies/aws/s3_encryption.rego`](../policies/aws/s3_encryption.rego) | [`s3_encryption_test.rego`](../policies/tests/s3_encryption_test.rego) | **CC6.1** | **SC-28** | **3.13.16** | **Req 3.5** | Blocks PR (`create` / `update`) if `sse_algorithm != "aws:kms"` |
| **Encryption in Transit (TLS)** | Azure | [`policies/azure/storage_tls.rego`](../policies/azure/storage_tls.rego) | [`storage_tls_test.rego`](../policies/tests/storage_tls_test.rego) | **CC6.7** | **SC-8** | **3.13.8** | **Req 4.2.1** | Blocks PR (`create` / `update`) if `min_tls_version` not in `{"TLS1_2", "TLS1_3"}` |
| **Access Control Standardization** | GCP | [`policies/gcp/gcs_uniform_access.rego`](../policies/gcp/gcs_uniform_access.rego) | [`gcs_uniform_access_test.rego`](../policies/tests/gcs_uniform_access_test.rego) | **CC6.1 / CC6.3** | **AC-3** | **3.1.1 / 3.1.2** | **Req 7.2** | Blocks PR (`create` / `update`) if `uniform_bucket_level_access != true` |

*Note: AWS plan evaluation runs offline out-of-the-box. Azure and GCP run `terraform validate` and `opa test` unconditionally, with live `terraform plan` evaluation enabled via `AZURE_OIDC_ENABLED` / `GCP_OIDC_ENABLED`.*

## 2. Pipeline Integrity, Attestation & Operational Controls

| Control Objective | Implementation Artifact | SOC 2 TSC | NIST 800-53 Rev. 5 | NIST 800-171 Rev. 2 | PCI DSS v4.0.1 | Audit Verification |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Change Control & Peer Review** | Branch Protection + [`01-pr-policy-gate.yml`](../.github/workflows/01-pr-policy-gate.yml) | **CC8.1** | **CM-3** | **3.4.3** | **Req 6.5.1** | Inspect closed PR history showing automated OPA status checks & bot comment |
| **Evidence Integrity & Non-Repudiation** | [`scripts/bundle_evidence.py`](../scripts/bundle_evidence.py) + Sigstore Cosign ([`02-evidence-attestation.yml`](../.github/workflows/02-evidence-attestation.yml)) | **CC7.2** | **AU-9** | **3.3.8** | **Req 10.3.2–10.3.4** | Run `cosign verify-blob` against Rekor transparency log & verify `payload_sha256` |
| **Immutable Evidence Retention (WORM)** | [`infra/aws/main.tf`](../infra/aws/main.tf) S3 Object Lock (`COMPLIANCE`, 7 yrs, Glacier IR @ 90d) | **CC7.2 / A1.2** | **AU-11** | **3.3.1 / 3.3.8** | **Req 10.5.1** | `aws s3api get-object-lock-configuration` (when `ENABLE_S3_WORM_UPLOAD=true`) |
| **Incident-Safe Drift Remediation** | [`03-auto-remediation.yml`](../.github/workflows/03-auto-remediation.yml) + `production-remediation` Gate | **CC7.4** | **IR-4 / CM-3** | **3.4.3 / 3.6.1** | **Req 6.5.1 / 11.5.2** | Inspect GitHub Environment approval log + pinned `remediate.tfplan` artifact |

*PCI DSS v4.0.1 Scoping Note: Requirements 3.5, 4.2.1, and 7.2 apply where system components store, process, transmit, or govern access to Cardholder Data Environment (CDE) / PAN scope. Evidence tamper protection (**Req 10.3.2–10.3.4**) is separated from retention (**Req 10.5.1**, ≥12 months with ≥3 months immediately available, exceeded by 7-year S3 Object Lock). Requirement **11.5.2** is mapped as a supporting cloud-configuration integrity control paired with **Req 6.5.1** change approval.*
