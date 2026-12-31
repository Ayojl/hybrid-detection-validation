# ADR-0002: On-premises DC01 on VMware; telemetry through Azure Monitor Agent

- **Status:** Accepted (refined by [ADR-0011](0011-tier0-arc-isolation-wef-fallback.md))
- **Date:** 2026-11-11
- **Deciders:** Project owner

## Context

The project has to show *hybrid* detection: identity attacks that start on-premises and carry
on into Entra ID. The owner already runs an AD DS lab on VMware. Azure Monitor Agent (AMA) is
Microsoft's supported collection agent, and for machines outside Azure it comes as an extension
of an **Azure Arc-enabled server**. Arc doesn't support Azure VMs, so it only matters here
because the DC sits outside Azure. Microsoft states there is no cost to use AMA itself
([AMA overview](https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-overview)).

## Decision

- DC01 runs on the existing VMware lab. No Azure VM is created for the domain controller.
- Telemetry is collected by **AMA** and defined by **Data Collection Rules** managed with Terraform.
- **How AMA reaches DC01's events depends on the Tier 0 subscription decision ([ADR-0011](0011-tier0-arc-isolation-wef-fallback.md)):**
  - with a dedicated Tier 0 subscription: DC01 and SYNC01 are Arc-connected (locked down) and run AMA directly;
  - otherwise (the **default**): DC01 and SYNC01 are **not** Arc-connected and forward events via
    WEF to the collector WEC01, which runs Arc and AMA.
- Existing lab configuration is reused and nothing is assumed. IPs, names and OS versions are
  discovered and recorded locally ([lab-requirements.md](../lab-requirements.md)).
- The lab network is isolated by a host-only network and a firewall VM ([ADR-0012](0012-lab-network-isolation.md)).

## Alternatives considered

| Option | Pros | Cons | Why not chosen |
|---|---|---|---|
| DC as Azure VM + AMA (no Arc) | Simpler | Not hybrid; compute cost | Owner decision |
| Legacy Log Analytics agent (MMA) | Familiar | Retired by Microsoft | Unsupported |

## Consequences

- An Arc-enabled DC pulls the Azure control plane into Tier 0. That is why ADR-0011 comes with
  conditions and a lockdown.
- The lab depends on outbound HTTPS through FW01. Outages give INCONCLUSIVE verdicts, not
  false FAILs ([ADR-0008](0008-three-layer-verdict-model.md)).
- Telemetry latency from on-premises has to be measured, not assumed.
