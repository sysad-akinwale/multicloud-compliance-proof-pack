terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "aws_region" {
  description = "AWS region for the audit evidence vault baseline."
  type        = string
  default     = "us-east-1"
}

variable "audit_vault_bucket_name" {
  description = "Globally unique S3 bucket name for immutable audit evidence."
  type        = string
  default     = "sysad-akinwale-grc-audit-vault"
}

variable "offline_plan" {
  description = "Skip live AWS STS/EC2 API checks for credential-free CI plan evaluation."
  type        = bool
  default     = true
}

provider "aws" {
  region                      = var.aws_region
  skip_credentials_validation = var.offline_plan
  skip_metadata_api_check     = var.offline_plan
  skip_requesting_account_id  = var.offline_plan
  skip_region_validation      = var.offline_plan
}

resource "aws_kms_key" "audit_vault_key" {
  description             = "CMK for GRC immutable audit evidence vault"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

resource "aws_s3_bucket" "audit_evidence_vault" {
  bucket              = var.audit_vault_bucket_name
  object_lock_enabled = true
}

resource "aws_s3_bucket_versioning" "audit_vault_versioning" {
  bucket = aws_s3_bucket.audit_evidence_vault.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "audit_vault_lock" {
  bucket = aws_s3_bucket.audit_evidence_vault.id

  rule {
    default_retention {
      mode  = "COMPLIANCE"
      years = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.audit_vault_versioning]
}

resource "aws_s3_bucket_lifecycle_configuration" "audit_vault_lifecycle" {
  bucket = aws_s3_bucket.audit_evidence_vault.id

  rule {
    id     = "tier-audit-evidence-to-glacier-ir"
    status = "Enabled"

    filter {}

    transition {
      days          = 90
      storage_class = "GLACIER_IR"
    }
  }

  depends_on = [aws_s3_bucket_versioning.audit_vault_versioning]
}

resource "aws_s3_bucket_server_side_encryption_configuration" "audit_vault_sse" {
  bucket = aws_s3_bucket.audit_evidence_vault.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.audit_vault_key.arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "audit_vault_pab" {
  bucket                  = aws_s3_bucket.audit_evidence_vault.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
