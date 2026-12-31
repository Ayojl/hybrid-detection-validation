# GitHub Phase Organization

> How the phases are tracked on GitHub. Each phase gets a **Milestone**, a **Label**, an **Issue** and (later) a **PR**. The "board" is just the Milestones page plus the Issues filtered by label.

## Phases at a glance

| Phase | Milestone | Label | Issue | Status | PR | Gate |
|---|---|---|---|---|---|---|
| **0 Foundations** | [#1 Phase 0: Foundations](https://github.com/Ayojl/hybrid-detection-validation/milestone/1) | `phase:0-foundations` | [#2](https://github.com/Ayojl/hybrid-detection-validation/issues/2) | `status:in-review` | — (initial) | — |
| **1 Azure foundation** | [#2 Phase 1: Azure foundation](https://github.com/Ayojl/hybrid-detection-validation/milestone/2) | `phase:1-azure` | [#3](https://github.com/Ayojl/hybrid-detection-validation/issues/3) | `status:in-review` | [#1](https://github.com/Ayojl/hybrid-detection-validation/pull/1) | — |
| **2 Lab isolation & telemetry** | [#3 Phase 2: Lab isolation & telemetry](https://github.com/Ayojl/hybrid-detection-validation/milestone/3) | `phase:2-lab` | [#4](https://github.com/Ayojl/hybrid-detection-validation/issues/4) | `status:todo` | — | `G-NET` `G-T0` `G-LIC` |
| **3 Detection engineering** | [#4 Phase 3: Detection engineering](https://github.com/Ayojl/hybrid-detection-validation/milestone/4) | `phase:3-detections` | [#5](https://github.com/Ayojl/hybrid-detection-validation/issues/5) | `status:todo` | — | `G-LIC` |
| **4 Validation engine** | [#5 Phase 4: Validation engine](https://github.com/Ayojl/hybrid-detection-validation/milestone/5) | `phase:4-engine` | [#6](https://github.com/Ayojl/hybrid-detection-validation/issues/6) | `status:todo` | — | `G-EXEC` `G-CLEAN` |
| **5 CI/CD & regression** | [#6 Phase 5: CI/CD & regression](https://github.com/Ayojl/hybrid-detection-validation/milestone/6) | `phase:5-cicd` | [#7](https://github.com/Ayojl/hybrid-detection-validation/issues/7) | `status:todo` | — | — |
| **6 Post-MVP** | [#7 Phase 6: Post-MVP](https://github.com/Ayojl/hybrid-detection-validation/milestone/7) | `phase:6-post-mvp` | [#8](https://github.com/Ayojl/hybrid-detection-validation/issues/8) | `status:todo` | — | — |

## How to use

### 1. Milestones page (source of truth for dates & progress)
**GitHub → Milestones:** https://github.com/Ayojl/hybrid-detection-validation/milestones
- One milestone per phase. It shows open/closed issues & PRs, % complete, and the **exit criteria** in the description.
- Move an issue/PR to the next milestone when it graduates.

### 2. Labels (quick filter)
**GitHub → Issues → Labels:** https://github.com/Ayojl/hybrid-detection-validation/labels
- `phase:0-foundations` … `phase:6-post-mvp` — which phase it belongs to
- `status:todo` → `status:in-progress` → `status:in-review` → `status:done` — lifecycle
- `area:infra` / `area:lab` / `area:detection` / `area:engine` — technical area
- `gate:G-NET` / `G-T0` / `G-LIC` — blocking gates

*Click any phase label to see all issues/PRs for that phase.*

Example: `phase:1-azure` → https://github.com/Ayojl/hybrid-detection-validation/labels/phase%3A1-azure

### 3. Issues (checklists)
Each Phase issue (#2-#8) has a **task checklist** copied from the `docs/roadmap.md` exit criteria. Tick boxes as you deliver; GitHub tracks the progress in the milestone.

- For sub-tasks, open a new issue with the same `phase:X` label and the same milestone — it rolls up automatically.

### 4. Pull Requests
- One PR per phase (or per chunk). Add the phase label + milestone before requesting review.
- PR #1 was labelled `phase:1-azure` + `area:infra` + `status:in-review` and assigned to **Milestone 2** — use it as the template for future phases.

### 5. Project board (optional, manual)
Classic Projects are sunset, and the new **Projects (beta)** has to be created in the UI. Until then, **Milestones** act as the board:
- **Todo:** issues with `status:todo`
- **In Progress:** `status:in-progress`
- **In Review:** `status:in-review` (PR open)
- **Done:** closed issues / merged PRs → `status:done`

To create a visual board:
1. GitHub → **Projects → New project → Board**
2. Add columns `Todo | In Progress | In Review | Done`
3. Add source **Milestones** as custom field, or auto-add issues with filter `label:phase:1-azure`
4. Link this file as the board README.

## Current state (2026-11-30)

- **Phase 0:** `status:in-review` — validator, schemas, safety core, CI done; waiting on the last CI green + owner review.
- **Phase 1:** `status:in-review` — workload Terraform implemented (plan-only) in PR #1, `terraform plan` review pending, no `apply` yet.
- **Phases 2-6:** `status:todo` — not started, gates closed.

## For maintainers

```bash
# Create a new task in Phase 2
gh issue create --title "Phase 2: Build FW01" --label "phase:2-lab,status:todo,area:lab" --milestone "Phase 2: Lab isolation & telemetry"

# Move PR to next phase
gh pr edit 1 --add-label "phase:2-lab" --remove-label "phase:1-azure"
gh api -X PATCH repos/Ayojl/hybrid-detection-validation/issues/1 -f milestone=3
```

See `docs/roadmap.md` for the authoritative phase definitions and `docs/architecture.md §8` for open decisions.
