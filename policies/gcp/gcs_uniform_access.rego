package terraform.gcp.storage

import rego.v1

deny contains msg if {
	some resource in input.resource_changes
	resource.type == "google_storage_bucket"
	some action in resource.change.actions
	action in {"create", "update"}
	ubla := object.get(resource.change.after, "uniform_bucket_level_access", false)
	ubla != true

	msg := sprintf(
		"[SOC2-CC6.1 | NIST-AC-3 | NIST-800-171-3.1.1 | PCI-DSS-4.0.1-7.2] GCP Storage Bucket '%s' must set uniform_bucket_level_access = true. Found: '%v'.",
		[resource.address, ubla],
	)
}
