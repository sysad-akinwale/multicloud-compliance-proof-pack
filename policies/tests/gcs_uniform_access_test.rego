package terraform.gcp.storage

import rego.v1

test_deny_fine_grained_acl_on_create if {
	mock_plan := {"resource_changes": [{
		"address": "google_storage_bucket.audit_bucket",
		"type": "google_storage_bucket",
		"change": {
			"actions": ["create"],
			"after": {"uniform_bucket_level_access": false},
		},
	}]}
	count(deny) == 1 with input as mock_plan
}

test_deny_uniform_access_disabled_on_update if {
	mock_plan := {"resource_changes": [{
		"address": "google_storage_bucket.audit_bucket",
		"type": "google_storage_bucket",
		"change": {
			"actions": ["update"],
			"after": {"uniform_bucket_level_access": false},
		},
	}]}
	count(deny) == 1 with input as mock_plan
}

test_allow_uniform_bucket_access if {
	mock_plan := {"resource_changes": [{
		"address": "google_storage_bucket.audit_bucket",
		"type": "google_storage_bucket",
		"change": {
			"actions": ["create"],
			"after": {"uniform_bucket_level_access": true},
		},
	}]}
	count(deny) == 0 with input as mock_plan
}
