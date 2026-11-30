output "workload_resource_group_id" {
  description = "ID of the workload resource group (workspace + Sentinel)."
  value       = azurerm_resource_group.workload.id
}

output "workload_resource_group_name" {
  description = "Name of the workload resource group."
  value       = azurerm_resource_group.workload.name
}

output "arc_resource_group_id" {
  description = "ID of the WEC01 Arc resource group (ADR-0011 fallback)."
  value       = azurerm_resource_group.arc_wec01.id
}

output "location" {
  description = "Azure region used for all workload resources (D10)."
  value       = azurerm_resource_group.workload.location
}

output "workspace_id" {
  description = "Log Analytics workspace ID (use for DCR associations and diagnostic settings)."
  value       = azurerm_log_analytics_workspace.hdv.id
}

output "workspace_name" {
  description = "Log Analytics workspace name."
  value       = azurerm_log_analytics_workspace.hdv.name
}

output "workspace_daily_quota_gb" {
  description = "Daily ingestion cap (hard cost guardrail)."
  value       = azurerm_log_analytics_workspace.hdv.daily_quota_gb
}

output "dcr_id" {
  description = "ID of the Windows Security DCR (apply association to WEC01 or Tier 0 agents in Phase 2)."
  value       = azurerm_monitor_data_collection_rule.windows_security.id
}

output "budget_id" {
  description = "Subscription budget ID (soft guardrail)."
  value       = azurerm_consumption_budget_subscription.hdv.id
}

output "sentinel_enabled" {
  description = "Whether Sentinel onboarding was created (trial start flag)."
  value       = var.enable_sentinel
}

output "sentinel_workspace_id" {
  description = "Sentinel onboarding resource ID (null if Sentinel not enabled)."
  value       = try(azurerm_sentinel_log_analytics_workspace_onboarding.hdv[0].id, null)
}
