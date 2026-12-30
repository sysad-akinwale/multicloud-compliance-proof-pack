#!/usr/bin/env bash
set -euo pipefail

if ! command -v gh >/dev/null 2>&1; then
  echo "Error: GitHub CLI (gh) is required. Install it and run 'gh auth login'."
  exit 1
fi

REPO_NAME="multicloud-compliance-proof-pack"
GITHUB_USER="$(gh api user --jq '.login')"

echo "[1/6] Initializing Git repository and pushing baseline to ${GITHUB_USER}/${REPO_NAME}..."
git init -b main
git add .
git commit -m "feat(grc): initialize multicloud-compliance-proof-pack baseline"
gh repo create "${REPO_NAME}" \
  --public \
  --description "Multi-Cloud Compliance-as-Code (AWS/Azure/GCP), Terraform + OPA v1 gates, Cosign attestation & HITL drift remediation" \
  --source=. \
  --remote=origin \
  --push

echo "[2/6] Adding repository discovery topics..."
gh repo edit "${GITHUB_USER}/${REPO_NAME}" \
  --add-topic grc-engineering \
  --add-topic compliance-as-code \
  --add-topic open-policy-agent \
  --add-topic terraform \
  --add-topic devsecops \
  --add-topic sigstore \
  --add-topic multi-cloud \
  --add-topic nist-800-53 \
  --add-topic soc2

echo "[3/6] Configuring Branch Protection on 'main'..."
gh api \
  --method PUT \
  -H "Accept: application/vnd.github+json" \
  "/repos/${GITHUB_USER}/${REPO_NAME}/branches/main/protection" \
  --input - <<'EOF'
{
  "required_status_checks": {
    "strict": true,
    "contexts": [
      "Verify Rego Control Logic",
      "Validate Terraform (aws)",
      "Validate Terraform (azure)",
      "Validate Terraform (gcp)",
      "Evaluate Plan (aws)",
      "Evaluate Plan (azure)",
      "Evaluate Plan (gcp)"
    ]
  },
  "enforce_admins": false,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1
  },
  "restrictions": null
}
EOF

echo "[4/6] Creating 'production-remediation' Environment with Required Reviewer..."
USER_ID="$(gh api user --jq '.id')"
gh api \
  --method PUT \
  -H "Accept: application/vnd.github+json" \
  "/repos/${GITHUB_USER}/${REPO_NAME}/environments/production-remediation" \
  --input - <<EOF
{
  "reviewers": [
    {
      "type": "User",
      "id": ${USER_ID}
    }
  ]
}
EOF

echo "[5/6] Staging deliberately non-compliant PR to capture live OPA policy block..."
git checkout -b test/non-compliant-s3-encryption
sed -i.bak -E 's/(sse_algorithm[[:space:]]*=[[:space:]]*)"aws:kms"/\1"AES256"/' infra/aws/main.tf
rm -f infra/aws/main.tf.bak
grep -qE 'sse_algorithm[[:space:]]*=[[:space:]]*"AES256"' infra/aws/main.tf

git add infra/aws/main.tf
git commit -m "test(aws): attempt unapproved AES256 S3 encryption downgrade"
git push -u origin test/non-compliant-s3-encryption

PR_URL="$(gh pr create \
  --base main \
  --head test/non-compliant-s3-encryption \
  --title "[Demo] Attempted S3 Encryption Downgrade (Expected OPA Gate Block)" \
  --body "Intentionally downgrades \`infra/aws/main.tf\` from \`aws:kms\` to \`AES256\` to demonstrate the deterministic **SOC2-CC6.1 / NIST-SC-28 / NIST-800-171-3.13.16** OPA v1 gate blocking non-compliant infrastructure prior to merge.")"

git checkout main

echo "[6/6] Complete!"
echo "  -> Repo URL: https://github.com/${GITHUB_USER}/${REPO_NAME}"
echo "  -> Demo PR:  ${PR_URL}"
echo "  -> Wait ~60s for the OPA bot comment and red check, then CLOSE (do not merge) the demo PR."
