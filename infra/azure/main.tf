terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.104"
    }
  }
}

variable "subscription_id" {
  description = "Target Azure subscription ID (placeholder used for offline validate)."
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "storage_account_name" {
  description = "Globally unique lowercase Azure Storage Account name."
  type        = string
  default     = "grcproofpackauditstore"
}

provider "azurerm" {
  features {}
  skip_provider_registration = true
  subscription_id            = var.subscription_id
}

resource "azurerm_resource_group" "grc_rg" {
  name     = "rg-grc-compliance-baseline"
  location = "East US"
}

resource "azurerm_storage_account" "audit_storage" {
  name                            = var.storage_account_name
  resource_group_name             = azurerm_resource_group.grc_rg.name
  location                        = azurerm_resource_group.grc_rg.location
  account_tier                    = "Standard"
  account_replication_type        = "GRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  https_traffic_only_enabled      = true
}
