variable "location" {
  description = "Azure region for all workload resources. Must match the region chosen in docs/architecture.md D10. Example: westeurope, eastus."
  type        = string
  default     = "westeurope"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.location))
    error_message = "Location must be a valid Azure region slug (lowercase, no spaces)."
  }
}

variable "workload_resource_group_name" {
  description = "Name of the workload resource group (Log Analytics + Sentinel)."
  type        = string
  default     = "rg-hdv-lab-workload"

  validation {
    condition     = can(regex("^[A-Za-z0-9._()-]{1,90}$", var.workload_resource_group_name))
    error_message = "Resource group name must be 1-90 chars: alphanumeric, ., _, (), -."
  }
}

variable "arc_resource_group_name" {
  description = "Name of the resource group that holds the WEC01 Arc resource (ADR-0011 fallback). Keep separate from the workload RG so a Tier 0 subscription can be introduced later without moving resources."
  type        = string
  default     = "rg-hdv-arc-wec01"
}

variable "workspace_name" {
  description = "Log Analytics workspace name. Must be globally unique within the subscription for the region? Use the lab-specific prefix."
  type        = string
  default     = "law-hdv-lab"

  validation {
    condition     = can(regex("^[A-Za-z0-9-]{4,63}$", var.workspace_name))
    error_message = "Workspace name must be 4-63 chars, alphanumeric and hyphens."
  }
}

variable "workspace_sku" {
  description = "Log Analytics SKU. PerGB2018 is the only Analytics plan with the 31-day Sentinel trial (see docs/cost-and-licensing.md)."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["PerGB2018", "CapacityReservation"], var.workspace_sku)
    error_message = "SKU must be PerGB2018 (default) or CapacityReservation (post-MVP only)."
  }
}

variable "workspace_retention_days" {
  description = "Analytics retention in days. 30 is the default (31 days included in ingestion when Sentinel enabled, see cost model). 90 is Sentinel's retention when enabled."
  type        = number
  default     = 30

  validation {
    condition     = var.workspace_retention_days >= 30 && var.workspace_retention_days <= 730
    error_message = "Retention must be 30-730 days."
  }
}

variable "workspace_daily_quota_gb" {
  description = "Daily ingestion cap in GB. This is the hard cost guardrail for the lab (docs/cost-and-licensing.md §5). When the cap is hit, ingestion stops and runs become INCONCLUSIVE by design - never silently drop detection gaps. Set to a small number for the lab (1-2 GB) and tune after measuring Usage table."
  type        = number
  default     = 1

  validation {
    condition     = var.workspace_daily_quota_gb > 0 && var.workspace_daily_quota_gb <= 10
    error_message = "Daily quota must be >0 and <=10 GB for the lab."
  }
}

variable "budget_amount" {
  description = "Monthly budget amount in the billing currency (owner decides D10). Alerts fire at 50%, 80%, 100%. The budget itself is not a hard stop - the daily cap is."
  type        = number
  default     = 20

  validation {
    condition     = var.budget_amount > 0 && var.budget_amount <= 1000
    error_message = "Budget amount must be >0 and <=1000 for the lab."
  }
}

variable "budget_start_date" {
  description = "Budget start date (YYYY-MM-DD). Budget is monthly, must be the 1st. Owner sets in tfvars (D10). Keep deterministic - no timestamp() in code."
  type        = string
  default     = "2026-12-01"

  validation {
    condition     = can(regex("^[0-9]{4}-[0-9]{2}-01$", var.budget_start_date))
    error_message = "Budget start date must be YYYY-MM-01 (first of month)."
  }
}

variable "enable_sentinel" {
  description = "Whether to onboard the workspace to Sentinel. Keep false until Phase 2 can onboard telemetry the same week so the 31-day trial covers tuning AND first validations (docs/cost-and-licensing.md §3). When true, Terraform creates the Sentinel onboarding resource."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to every resource. Required: project=hdv, env=lab for cost analysis."
  type        = map(string)
  default = {
    project = "hdv"
    env     = "lab"
  }

  validation {
    condition     = lookup(var.tags, "project", "") == "hdv" && lookup(var.tags, "env", "") == "lab"
    error_message = "Tags must include project=hdv and env=lab."
  }
}

variable "alert_email_addresses" {
  description = "Email addresses that receive budget alerts. Owner's lab admin email. Empty means no action group is created (budget still exists without notifications - not recommended)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for e in var.alert_email_addresses : can(regex("^[^@]+@[^@]+\\.[^@]+$", e))])
    error_message = "Each alert email must be a valid email address."
  }
}

variable "enable_wef_dcr" {
  description = "Create the WEF collector DCR (WindowsEvent table). Enable only when WEC01 exists (Phase 2 Module 2.2)."
  type        = bool
  default     = false
}
