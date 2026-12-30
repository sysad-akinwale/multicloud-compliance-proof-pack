package terraform.azure.storage

import rego.v1

allowed_tls_versions := {"TLS1_2", "TLS1_3"}

deny contains msg if {
	some resource in input.resource_changes
	resource.type == "azurerm_storage_account"
	some action in resource.change.actions
	action in {"create", "update"}
	tls := object.get(resource.change.after, "min_tls_version", "UNSET")
	not tls in allowed_tls_versions

	msg := sprintf(
		"[SOC2-CC6.7 | NIST-SC-8 | NIST-800-171-3.13.8 | PCI-DSS-4.0.1-4.2.1] Azure Storage Account '%s' must enforce min_tls_version in {'TLS1_2', 'TLS1_3'}. Found: '%s'.",
		[resource.address, tls],
	)
}
