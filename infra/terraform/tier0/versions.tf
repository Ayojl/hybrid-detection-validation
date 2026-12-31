# Tier 0 subscription root module - empty until D5 is decided.
# This file exists so `terraform init -backend=false && terraform validate` succeeds in CI
# without requiring Azure credentials.
terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

provider "azurerm" {
  features {}
}
