# Workload Terraform root module (Phase 1)

This is the **only** Terraform root module CI is allowed to `plan`. It deploys into the **workload (lab) subscription** and only creates lab-scoped resources.

## What it creates

| Resource | Guardrail |
|---|---|
| `azurerm_resource_group.workload` | Workspace + Sentinel |
| `azurerm_resource_group.arc_wec01` | WEC01 Arc resource (ADR-0011 fallback) |
| `azurerm_log_analytics_workspace.hdv` | `PerGB2018`, `daily_quota_gb = 1` (hard cap), `retention_in_days = 30` |
| `azurerm_sentinel_log_analytics_workspace_onboarding.hdv` | Conditional on `enable_sentinel` (keep `false` until Phase 2) |
| `azurerm_monitor_data_collection_rule.windows_security` | **Explicit XPath only** (4662, 4624 LogonType 3, 4769/4771, 4720/4728..., 4719/1102). Never `Security!*` |
| `azurerm_monitor_data_collection_rule.wef_windows_event` | Conditional on `enable_wef_dcr` (WEC01 only) |
| `azurerm_monitor_action_group.budget` + `azurerm_consumption_budget_subscription.hdv` | 50/80/90/100% alerts (Actual + Forecasted) |

No Defender plans, no `azurerm_security_center_subscription_pricing`, no Arc resources for DC01/SYNC01 (those belong in `../tier0/`, and only if a dedicated Tier 0 subscription exists).

## Usage (plan-only)

```bash
cd infra/terraform/workload

# One-time: install Terraform >=1.9 and configure Azure CLI or OIDC.
# Do not store secrets in tfvars - use `az login` or environment variables.

cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your D10 values (location, budget_amount, alert email...)

terraform init -upgrade
terraform fmt -check
terraform validate
terraform plan -out tfplan
# Review the plan. Do NOT `apply` without explicit owner approval on the PR.
```

The backend is local for Phase 1. If you want Azure Storage state (D10), uncomment the `backend "azurerm"` block in `versions.tf` and create the state storage separately (never in this module).

## CI

The `validate` workflow runs on every PR:

* `terraform fmt -check -recursive`
* `terraform init -backend=false` + `terraform validate` for `workload/` and `tier0/` (tier0 is empty, so init/validate succeeds trivially)
* `tflint --init --recursive` (rules in `../.tflint.hcl`)
* `checkov -d . --framework terraform --quiet --compact` (IaC security scan, soft-fail)

No `plan` or `apply` runs in CI — there are no credentials for it.

## Destroy

```bash
terraform destroy -target=azurerm_sentinel_log_analytics_workspace_onboarding.hdv  # if enabled
terraform destroy
# Then delete the resource groups if `prevent_deletion_if_contains_resources` was false.
# Workspace soft-delete: `az monitor log-analytics workspace recover` within 14 days if needed.
```
