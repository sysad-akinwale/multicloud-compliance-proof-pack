package terraform.aws.s3

import rego.v1

deny contains msg if {
	some resource in input.resource_changes
	resource.type == "aws_s3_bucket_server_side_encryption_configuration"
	some action in resource.change.actions
	action in {"create", "update"}
	some rule in resource.change.after.rule
	some default_enc in rule.apply_server_side_encryption_by_default
	sse := object.get(default_enc, "sse_algorithm", "UNSET")
	sse != "aws:kms"

	msg := sprintf(
		"[SOC2-CC6.1 | NIST-SC-28 | NIST-800-171-3.13.16 | PCI-DSS-4.0.1-3.5] AWS S3 encryption config '%s' must enforce 'aws:kms'. Found: '%s'.",
		[resource.address, sse],
	)
}
