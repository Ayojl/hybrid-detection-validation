# Workload subscription - MVP infrastructure (Phase 1)
# All resources are plan-only until explicit owner approval. No `apply` in CI.
# Cost guardrails are implemented before any ingestion:
#   - daily cap (workspace_daily_quota_gb)
#   - budget with 50/80/100% alerts
#   - DCRs with explicit XPath filters (never All)
#   - tags project=hdv env=lab

locals {
  common_tags = var.tags

  # Budget period: Monthly budgets must start on the 1st. End = start + 12 months.
  # Use explicit var.budget_start_date (owner sets in tfvars) to keep plan deterministic.
  # Do not use timestamp() - it makes every plan show a diff.
  budget_start = var.budget_start_date
  budget_end   = formatdate("YYYY-MM-01", timeadd("${var.budget_start_date}T00:00:00Z", "8760h"))

  # Sentinel retention vs analytics retention: when Sentinel is onboarded, retention
  # is 90 days inclusive per search excerpts; keep analytics retention at var value
  # and let Sentinel extend it - no extra charge at default.
  dcr_name = "dcr-hdv-windows-security"
}

data "azurerm_subscription" "current" {}

resource "azurerm_resource_group" "workload" {
  name     = var.workload_resource_group_name
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "arc_wec01" {
  name     = var.arc_resource_group_name
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_log_analytics_workspace" "hdv" {
  name                = var.workspace_name
  location            = azurerm_resource_group.workload.location
  resource_group_name = azurerm_resource_group.workload.name
  sku                 = var.workspace_sku
  retention_in_days   = var.workspace_retention_days
  daily_quota_gb      = var.workspace_daily_quota_gb

  # Cost guardrail: internet ingestion enabled; hard cap via daily_quota_gb above.
  internet_ingestion_enabled = true
  internet_query_enabled     = true

  tags = local.common_tags
}

# Sentinel onboarding. Controlled by var.enable_sentinel so the 31-day trial
# does not start before Phase 2 is ready (docs/cost-and-licensing.md §3).
resource "azurerm_sentinel_log_analytics_workspace_onboarding" "hdv" {
  count                        = var.enable_sentinel ? 1 : 0
  workspace_id                 = azurerm_log_analytics_workspace.hdv.id
  customer_managed_key_enabled = false
}

# Budget - subscription scope. This is the soft guardrail (alerts); the workspace
# daily cap is the hard guardrail. Amount is owner-decided D10.
resource "azurerm_monitor_action_group" "budget" {
  count               = length(var.alert_email_addresses) > 0 ? 1 : 0
  name                = "ag-hdv-budget"
  resource_group_name = azurerm_resource_group.workload.name
  short_name          = "hdv-budget"

  dynamic "email_receiver" {
    for_each = var.alert_email_addresses
    content {
      name          = "email-${email_receiver.key}"
      email_address = email_receiver.value
    }
  }

  tags = local.common_tags
}

resource "azurerm_consumption_budget_subscription" "hdv" {
  name            = "budget-hdv-lab"
  subscription_id = data.azurerm_subscription.current.id
  amount          = var.budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = "${local.budget_start}T00:00:00Z"
    end_date   = "${local.budget_end}T00:00:00Z"
  }

  # 50%, 80%, 90%, 100% notifications. 90% forecasted for early warning before cap.
  notification {
    enabled        = true
    threshold      = 50
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = var.alert_email_addresses
    contact_groups = length(var.alert_email_addresses) > 0 ? [azurerm_monitor_action_group.budget[0].id] : []
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = var.alert_email_addresses
    contact_groups = length(var.alert_email_addresses) > 0 ? [azurerm_monitor_action_group.budget[0].id] : []
  }

  notification {
    enabled        = true
    threshold      = 90
    operator       = "GreaterThan"
    threshold_type = "Forecasted"

    contact_emails = var.alert_email_addresses
    contact_groups = length(var.alert_email_addresses) > 0 ? [azurerm_monitor_action_group.budget[0].id] : []
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = var.alert_email_addresses
    contact_groups = length(var.alert_email_addresses) > 0 ? [azurerm_monitor_action_group.budget[0].id] : []
  }

  # Budget filters: only resources tagged project=hdv are counted? Azure budgets
  # at subscription scope can filter by RG or tags via `filter` block (azurerm >=3.90).
  # Keep unfiltered for now; cost analysis uses tags. Add filter when tags are proven:
  # filter {
  #   dimension {
  #     name = "ResourceId"
  #     values = [azurerm_resource_group.workload.id, azurerm_resource_group.arc_wec01.id]
  #   }
  # }
}

# ---------------------------------------------------------------------------
# Data Collection Rule - Windows Security Events (Phase 2, scaffold)
# This DCR is the telemetry guardrail: explicit XPath, never "All Security Events".
# It is defined now so `terraform plan` shows the intended filter, but it is
# NOT associated to any Arc/AMA agent until Module 2.2 brings WEC01 online.
# Volume model in docs/cost-and-licensing.md §2: 1.5KB/event, 15-180 MB/day.
# ---------------------------------------------------------------------------
resource "azurerm_monitor_data_collection_rule" "windows_security" {
  name                = local.dcr_name
  location            = azurerm_resource_group.workload.location
  resource_group_name = azurerm_resource_group.workload.name
  kind                = "Windows"

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.hdv.id
      name                  = "law-hdv"
    }
  }

  data_flow {
    streams      = ["Microsoft-SecurityEvent"]
    destinations = ["law-hdv"]
    # Also forward to WindowsEvent table when using WEF collector path:
    #   streams = ["Microsoft-WindowsEvent"]
  }

  data_sources {
    windows_event_log {
      streams        = ["Microsoft-SecurityEvent"]
      x_path_queries = local.security_event_xpaths
      name           = "securityEventDataSource"
    }
  }

  description = "HDV lab: filtered SecurityEvent ingestion for DCSync/4624/4662. Phase 2 will add WEF/WindowsEvent variant."
  tags        = local.common_tags
}

locals {
  # Explicit allow-list - never "Security!*". Tuned per docs/dcsync-detection-design.md
  # and data-flow.md §3 audit prerequisites. System volume placeholders - measured in Phase 2.
  security_event_xpaths = [
    # DCSync detection: 4662 on domainDNS + 4624 LogonType 3 source attribution
    "Security!*[System[(EventID=4662)]]",
    "Security!*[System[(EventID=4624) and EventData[Data[@Name='LogonType']='3']]]",
    # Kerberoasting / ticket events
    "Security!*[System[(EventID=4769)]]",
    "Security!*[System[(EventID=4771)]]",
    # Account & group changes
    "Security!*[System[(EventID=4720 or EventID=4728 or EventID=4732 or EventID=4756)]]",
    # Audit policy & log clear
    "Security!*[System[(EventID=4719 or EventID=1102)]]",
    # Optional: 4688 command line (WS01) - enable only on WS01's DCR association
    # "Security!*[System[(EventID=4688)]]",
  ]
}

# Optional second DCR for the WEF collector path (WEC01 -> WindowsEvent table).
# Keep as a separate rule so Tier 0 machines never send 4688 directly.
# Created only when var.enable_wef_dcr is true - disabled by default until WEC01 exists.

resource "azurerm_monitor_data_collection_rule" "wef_windows_event" {
  count               = var.enable_wef_dcr ? 1 : 0
  name                = "dcr-hdv-wef-wec01"
  location            = azurerm_resource_group.workload.location
  resource_group_name = azurerm_resource_group.workload.name
  kind                = "Windows"

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.hdv.id
      name                  = "law-hdv"
    }
  }

  data_flow {
    streams      = ["Microsoft-WindowsEvent"]
    destinations = ["law-hdv"]
  }

  data_sources {
    windows_event_log {
      streams        = ["Microsoft-WindowsEvent"]
      x_path_queries = local.wef_xpaths
      name           = "wefDataSource"
    }
  }

  description = "HDV lab: WEF forwarded events via WEC01 Arc+AMA (ADR-0011 fallback). Disabled until WEC01 exists."
  tags        = local.common_tags
}

locals {
  wef_xpaths = [
    "ForwardedEvents!*[System[(EventID=4662)]]",
    "ForwardedEvents!*[System[(EventID=4624)]]",
    "ForwardedEvents!*[System[(EventID=4720)]]",
    "ForwardedEvents!*[System[(EventID=4769)]]",
  ]
}

# ---------------------------------------------------------------------------
# Sentinel watchlist placeholder (Phase 3) - HDV_DomainControllers
# Resource `azurerm_sentinel_watchlist` requires the workspace to be onboarded.
# Keep commented until Sentinel trial starts and D3 list is known:
#
# resource "azurerm_sentinel_watchlist" "domain_controllers" {
#   count                      = var.enable_sentinel ? 1 : 0
#   name                       = "HDV_DomainControllers"
#   workspace_id               = azurerm_log_analytics_workspace.hdv.id
#   display_name               = "HDV Domain Controllers"
#   description                = "Lab DC hostnames/SIDs for DET-AD-001 allowlist"
#   provider                   = "HDV"
#   source                     = "lab.local.yml discovery D3"
#   default_duration           = "P14D"
#   labels                     = ["HDV"]
#   content_type               = "text/csv"
#   depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.hdv]
# }
#
# AzureActivity log export is free and always on once Sentinel is enabled - no
# diagnostic setting needed for it. Entra diagnostic settings (AuditLogs,
# SignInLogs) are Phase 2 Module 2.3 and live in this file after LIC-001 is run.
# ---------------------------------------------------------------------------

# Guardrail: ensure no Defender plans are accidentally enabled in the workload sub.
# No `azurerm_security_center_subscription_pricing` resource is declared here by design.
# If Defender is needed post-MVP, it gets its own file and an ADR.
