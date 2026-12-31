# ADR-0001: Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-11-11
- **Deciders:** Project owner

## Context

The project covers on-premises AD DS, Entra ID, Azure monitoring, detection engineering and
CI/CD. Several choices here (where the DC runs, which sync engine, how alerts are read) are
expensive to undo, and reviewers and recruiters will ask about them. I want the reasoning to be
traceable.

## Decision

We will record architecturally significant decisions as ADRs in `docs/adr/` using the
template in `0000-template.md`, and reference the governing ADR from code and docs.

## Consequences

- Positive: decisions can be reviewed in pull requests; the trade-offs are written down.
- Negative: a bit of documentation work per decision.
