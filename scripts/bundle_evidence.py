#!/usr/bin/env python3
"""Assemble a canonical, hash-verifiable GRC compliance evidence bundle."""

import hashlib
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path


def sha256_file(filepath: Path) -> str:
    hasher = hashlib.sha256()
    with filepath.open("rb") as f:
        for chunk in iter(lambda: f.read(8192), b""):
            hasher.update(chunk)
    return hasher.hexdigest()


def hash_policy_directory(policy_dir: Path) -> dict:
    rego_files = sorted(policy_dir.rglob("*.rego"))
    if not rego_files:
        raise ValueError(f"No .rego files found in {policy_dir}")

    per_file = {
        str(path.as_posix()): sha256_file(path) for path in rego_files
    }
    combined = hashlib.sha256(
        json.dumps(per_file, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return {
        "files_sha256": per_file,
        "bundle_sha256": combined,
    }


def build_evidence_bundle(
    cloud_provider: str,
    plan_path: Path,
    policy_dir: Path,
    opa_output_path: Path,
    output_path: Path,
    allow_failed: bool = False,
) -> int:
    with opa_output_path.open("r", encoding="utf-8") as f:
        opa_results = json.load(f)

    if not isinstance(opa_results, list) or not opa_results:
        raise ValueError(
            "Conftest output is empty; refusing to emit an unverified PASS bundle."
        )

    failure_count = sum(len(entry.get("failures") or []) for entry in opa_results)
    derived_status = "PASS" if failure_count == 0 else "FAIL"

    payload = {
        "schema_version": "1.1.0",
        "timestamp_utc": datetime.now(timezone.utc).isoformat(),
        "cloud_provider": cloud_provider,
        "compliance_status": derived_status,
        "failure_count": failure_count,
        "provenance": {
            "repository": os.getenv("GITHUB_REPOSITORY", "local"),
            "commit_sha": os.getenv("GITHUB_SHA", "uncommitted"),
            "workflow_run_id": os.getenv("GITHUB_RUN_ID", "0"),
            "workflow_run_attempt": os.getenv("GITHUB_RUN_ATTEMPT", "1"),
            "actor": os.getenv("GITHUB_ACTOR", "unknown"),
            "ref": os.getenv("GITHUB_REF", "unknown"),
        },
        "artifacts": {
            "terraform_plan_sha256": sha256_file(plan_path),
            "policies": hash_policy_directory(policy_dir),
            "conftest_evaluation": opa_results,
        },
    }

    canonical_payload = json.dumps(payload, sort_keys=True, separators=(",", ":"))
    payload_digest = hashlib.sha256(canonical_payload.encode("utf-8")).hexdigest()

    document = {
        "payload": payload,
        "payload_sha256": payload_digest,
    }

    with output_path.open("w", encoding="utf-8") as out:
        json.dump(document, out, sort_keys=True, indent=2)

    print(f"[+] Evidence bundle written to {output_path}")
    print(f"[+] Derived status: {derived_status} (failures={failure_count})")
    print(f"[+] Payload SHA-256: {payload_digest}")

    if derived_status != "PASS" and not allow_failed:
        return 1
    return 0


def main() -> None:
    args = sys.argv[1:]
    allow_failed = "--allow-failed" in args
    positional = [a for a in args if a != "--allow-failed"]

    if len(positional) != 5:
        print(
            "Usage: bundle_evidence.py <cloud> <plan.json> <policy_dir> <conftest.json> <out.json> [--allow-failed]"
        )
        sys.exit(2)

    exit_code = build_evidence_bundle(
        cloud_provider=positional[0],
        plan_path=Path(positional[1]),
        policy_dir=Path(positional[2]),
        opa_output_path=Path(positional[3]),
        output_path=Path(positional[4]),
        allow_failed=allow_failed,
    )
    sys.exit(exit_code)


if __name__ == "__main__":
    main()
