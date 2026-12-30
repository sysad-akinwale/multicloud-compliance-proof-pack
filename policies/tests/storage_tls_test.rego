package terraform.azure.storage

import rego.v1

test_deny_tls_1_0_on_create if {
	mock_plan := {"resource_changes": [{
		"address": "azurerm_storage_account.audit_storage",
		"type": "azurerm_storage_account",
		"change": {
			"actions": ["create"],
			"after": {"min_tls_version": "TLS1_0"},
		},
	}]}
	count(deny) == 1 with input as mock_plan
}

test_deny_tls_1_1_on_update if {
	mock_plan := {"resource_changes": [{
		"address": "azurerm_storage_account.audit_storage",
		"type": "azurerm_storage_account",
		"change": {
			"actions": ["update"],
			"after": {"min_tls_version": "TLS1_1"},
		},
	}]}
	count(deny) == 1 with input as mock_plan
}

test_allow_tls_1_2 if {
	mock_plan := {"resource_changes": [{
		"address": "azurerm_storage_account.audit_storage",
		"type": "azurerm_storage_account",
		"change": {
			"actions": ["create"],
			"after": {"min_tls_version": "TLS1_2"},
		},
	}]}
	count(deny) == 0 with input as mock_plan
}

test_allow_tls_1_3 if {
	mock_plan := {"resource_changes": [{
		"address": "azurerm_storage_account.audit_storage",
		"type": "azurerm_storage_account",
		"change": {
			"actions": ["create"],
			"after": {"min_tls_version": "TLS1_3"},
		},
	}]}
	count(deny) == 0 with input as mock_plan
}
