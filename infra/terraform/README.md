# Terraform: Azure infrastructure

**Phase 1: the workload module is implemented (plan-only).** The Tier 0 module is scaffolded but empty, pending D5.
No `apply` has run; state is local and not committed.

## Layout

| Root module | Subscription | Content | Who applies |
|---|---|---|---|
| `workload/` | Workload (lab) subscription | Resource groups, Log Analytics workspace, Sentinel onboarding, DCRs, Activity log and Entra diagnostic settings, Arc resource group for **WEC01**, budgets, tags, workspace-scoped CI role assignments | Owner, manually, after review |
| `tier0/` | **Dedicated Tier 0 subscription**, only if it exists ([ADR-0011](../../docs/adr/0011-tier0-arc-isolation-wef-fallback.md)) | Arc resource group for DC01/SYNC01, Activity log export, no policy assignments with remediation | Owner only. **No CI identity can plan or apply it** |

Contents: `workload/versions.tf`, `workload/variables.tf`, `workload/main.tf`, `workload/outputs.tf`, `workload/terraform.tfvars.example`, `workload/README.md`, `tier0/versions.tf` + placeholder `tier0/main.tf`, `.tflint.hcl`.

## Rules

- `terraform apply` is a manual step and runs only after explicit approval on the PR that introduces the `plan`.
- State and `*.tfvars` are never committed (see `.gitignore`); backend is local for Phase 1 (see the `workload/versions.tf` comment for the `azurerm` backend once D10 is decided).
- CI role assignments (Phase 5) will be scoped to the **workspace resource**, never to a resource group, subscription or Arc resource. None exist yet.
- CI runs `fmt -check`, `validate -backend=false`, `tflint --init --recursive`, and `checkov` — never `plan` or `apply` (no credentials).
- Cost guardrails are already in code: `daily_quota_gb = 1` (hard cap, `INCONCLUSIVE` when hit), `azurerm_consumption_budget_subscription` with 50/80/90/100% alerts, explicit XPath DCRs (never `All`), tags `project=hdv env=lab`.
