terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
  }

  # Backend is decided in Phase 1, D10. Local state is used for `plan` review.
  # Do NOT commit state or tfvars. See .gitignore and docs/adr/0004*.
  # When an Azure backend is chosen, add:
  # backend "azurerm" {
  #   resource_group_name  = "rg-hdv-tfstate"
  #   storage_account_name = "sthdvtfstateXXXX"
  #   container_name       = "tfstate"
  #   key                  = "workload.terraform.tfstate"
  #   use_oidc             = true
  # }
}

provider "azurerm" {
  features {
    log_analytics_workspace {
      permanently_delete_on_destroy = false
    }
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
  # Authentication is via Azure CLI or OIDC (Phase 5). No client secrets in code.
}

provider "azapi" {}
