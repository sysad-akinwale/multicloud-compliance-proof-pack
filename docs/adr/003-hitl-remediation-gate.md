# ADR 003: Human-in-the-Loop (HITL) Approval Gates for Drift Auto-Remediation

* **Status:** Accepted
* **Date:** 2026-12-30
* **Control Mapping:** SOC 2 CC7.4, CC8.1 | NIST 800-53 IR-4, CM-3 | NIST 800-171 Rev. 2 3.4.3, 3.6.1 | PCI DSS v4.0.1 Req 6.5.1, 11.5.2

## Context
When out-of-band configuration drift occurs in production, zero-touch remediation (`terraform apply -auto-approve`) minimizes Mean Time to Remediate (MTTR) but risks reverting an emergency hotfix intentionally applied during an active incident. Additionally, running a blind `terraform apply` on a fresh runner introduces a TOCTOU gap where the applied state differs from what the engineer reviewed.

## Decision
Implement a **two-stage drift loop (`03-auto-remediation.yml`)**:
1. `detect-drift` executes `terraform plan -detailed-exitcode -var="offline_plan=false" -out=remediate.tfplan`, uploads the exact binary plan artifact (`remediate-plan-<run_id>`), and opens a labeled GitHub Issue when exit code `2` indicates drift.
2. `approve-and-remediate` pauses at the **`production-remediation` Protected Environment** (Required Reviewers). Upon approval, it downloads and executes `terraform apply -input=false remediate.tfplan` so only the exact reviewed change executes.

## Consequences & Trade-Offs
* **Pros:**
  * Prevents automated compliance workflows from overriding active incident mitigations.
  * Eliminates plan-vs-apply drift via artifact pinning.
  * Records the approving reviewer's identity and timestamp in the GitHub audit trail for change-control evidence.
* **Cons / Mitigations:**
  * *Trade-off:* Higher MTTR than zero-touch remediation.
  * *Mitigation:* High-priority issue labeling (`compliance-drift`, `requires-approval`) enables alerting SLAs for on-call review.
