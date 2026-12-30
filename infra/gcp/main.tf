terraform {
  required_version = ">= 1.6.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

variable "project_id" {
  description = "Target GCP project ID."
  type        = string
  default     = "grc-compliance-baseline-prod"
}

variable "bucket_name" {
  description = "Globally unique GCS bucket name for audit evidence."
  type        = string
  default     = "grc-proofpack-gcp-audit-vault"
}

provider "google" {
  project = var.project_id
  region  = "us-central1"
}

resource "google_storage_bucket" "audit_bucket" {
  name                        = var.bucket_name
  location                    = "US"
  force_destroy               = false
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }
}
