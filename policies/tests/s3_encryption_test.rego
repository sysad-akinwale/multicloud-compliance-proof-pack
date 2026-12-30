package terraform.aws.s3

import rego.v1

test_deny_aes256_on_create if {
	mock_plan := {"resource_changes": [{
		"address": "aws_s3_bucket_server_side_encryption_configuration.audit_vault_sse",
		"type": "aws_s3_bucket_server_side_encryption_configuration",
		"change": {
			"actions": ["create"],
			"after": {"rule": [{"apply_server_side_encryption_by_default": [{"sse_algorithm": "AES256"}]}]},
		},
	}]}
	count(deny) == 1 with input as mock_plan
}

test_deny_aes256_on_update if {
	mock_plan := {"resource_changes": [{
		"address": "aws_s3_bucket_server_side_encryption_configuration.audit_vault_sse",
		"type": "aws_s3_bucket_server_side_encryption_configuration",
		"change": {
			"actions": ["update"],
			"after": {"rule": [{"apply_server_side_encryption_by_default": [{"sse_algorithm": "AES256"}]}]},
		},
	}]}
	count(deny) == 1 with input as mock_plan
}

test_allow_kms_encryption if {
	mock_plan := {"resource_changes": [{
		"address": "aws_s3_bucket_server_side_encryption_configuration.audit_vault_sse",
		"type": "aws_s3_bucket_server_side_encryption_configuration",
		"change": {
			"actions": ["create"],
			"after": {"rule": [{"apply_server_side_encryption_by_default": [{"sse_algorithm": "aws:kms"}]}]},
		},
	}]}
	count(deny) == 0 with input as mock_plan
}
