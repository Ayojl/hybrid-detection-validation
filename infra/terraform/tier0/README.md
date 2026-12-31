# Tier 0 Terraform root module (conditional, Phase 1)

This module is **empty by design** until the owner decides D5, the **dedicated Tier 0 subscription**.

Once created, it will hold Arc resources for **DC01/SYNC01 only** plus their Activity log export. No CI identity can `plan` or `apply` it — owner only (see docs/adr/0011* and docs/architecture.md §6).

Until then, `terraform init -backend=false && terraform validate` on this empty module succeeds trivially in CI, which proves the repo layout is right without needing credentials.
