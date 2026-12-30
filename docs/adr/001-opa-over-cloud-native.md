# ADR 001: Unified Open Policy Agent (OPA) Gates Over Cloud-Native Policy Engines

* **Status:** Accepted
* **Date:** 2026-12-30
* **Control Mapping:** SOC 2 CC6.1, CC8.1 | NIST 800-53 CM-2, CM-3 | NIST 800-171 Rev. 2 3.4.2, 3.4.3 | PCI DSS v4.0.1 Req 6.5.1

## Context
Operating across AWS, Azure, and GCP introduces three separate native policy engines (AWS Config / SCPs, Azure Policy, GCP Organization Policy). Relying exclusively on cloud-native controls introduces policy drift across providers, delays feedback until post-deployment (detective rather than preventive), and requires compliance engineers to maintain three distinct DSLs.

## Decision
Adopt **Open Policy Agent (OPA) / Rego v1** executed via checksum-verified **Conftest** inside GitHub Actions PR workflows (`01-pr-policy-gate.yml`) to evaluate compiled **Terraform JSON execution plans (`tfplan.json`)** prior to provisioning.

## Consequences & Trade-Offs
* **Pros:**
  * Single declarative policy language (Rego v1) across AWS, Azure, and GCP.
  * Shift-left enforcement: blocks non-compliant `create` and `update` changes at Pull Request time before API calls reach cloud providers.
  * Policy logic is unit-tested (`opa test policies/ -v`) alongside infrastructure code.
* **Cons / Mitigations:**
  * *Trade-off:* CI/CD gates do not catch out-of-band console modifications ("ClickOps").
  * *Mitigation:* Pair PR gates with `03-auto-remediation.yml` drift detection and cloud-native guardrails (SCPs / Azure Policy / Org Policy) as defense-in-depth.
  * *Trade-off:* `azurerm` and `google` providers require cloud auth during `terraform plan`, whereas AWS supports offline planning via `skip_*` flags.
  * *Mitigation:* Run `terraform validate` and `opa test` unconditionally on all three clouds; gate live Azure/GCP `terraform plan` steps explicitly behind OIDC repository variables (`AZURE_OIDC_ENABLED`, `GCP_OIDC_ENABLED`) rather than faking offline plan outputs.
