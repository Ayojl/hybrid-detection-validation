# Empty by design. If the owner creates a dedicated Tier 0 subscription (D5),
# this file will hold:
#   - azurerm_resource_group.tier0_arc
#   - azurerm_monitor_diagnostic_setting for Activity log -> Sentinel workspace is NOT here
#   - NO azurerm_role_assignment for CI (forbidden by ADR-0011 / architecture.md §6)
#   - NO sentinel or DCR resources that belong in the workload sub.
#
# Nothing here is applied by CI. Owner applies manually after G-NET PASS.
#
# Placeholder to keep `terraform validate` happy: no resources.
