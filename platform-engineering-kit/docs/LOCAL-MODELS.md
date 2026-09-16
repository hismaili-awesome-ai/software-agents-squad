# Local models

> **Status: roadmap, not shipped.** Nothing in this kit routes to a local model today. Every
> agent's `model:` field names a hosted Claude tier. This document records which roles are
> candidates and what would have to be true before moving one — it does not describe current
> behaviour.

Workspace principle #1 is to route each subtask to the cheapest tool that does it *correctly and
deterministically*, preferring local inference (Ollama, MLX) where that is sufficient. The kit is
structured so that swap is possible later: each role has a narrow mandate, a single input
artifact and a defined output shape, which is exactly the shape a smaller model can hold.

## Where the cost actually is

| Role | Model today | Why |
|---|---|---|
| `platform-architect` | opus / high | open-ended design: provisioning boundary, tenancy model, mesh posture |
| `platform-auditor` | opus / high | adversarial security reasoning against cited authority |
| `platform-specifier`, `platform-sme`, `platform-implementer`, `platform-qa` | sonnet / medium | structured transformation between defined artifact shapes |
| `platform-preflight`, `platform-triage` | sonnet / low | detection and routing against a fixed taxonomy |

The two opus roles are the ones whose output a cheaper model measurably degrades, and they are
deliberately the only two.

## Candidates, in order

1. **`platform-preflight`** — the best candidate by a distance. It runs fixed probes and fills a
   table; almost all of its value is in the shell commands, not the reasoning. A local model, or
   for most of it no model at all.
2. **`platform-triage`** — classification against a fixed taxonomy, with the protocol skill
   supplying the rules. Deterministic enough to be a strong second.
3. **`platform-qa`** — only the parts that read tool output and fill the acceptance-criteria
   matrix. The design-conformance judgement is not a local-model task.

The Architect and Auditor are not candidates.

## What would have to be true first

- **Tool calling that holds up over a long turn.** Every one of these roles reads files, runs
  commands and writes an artifact. A model that loses the tool-call format mid-run produces a
  half-written artifact, which is worse than no artifact — the next stage consumes it as fact.
- **A structured-output guarantee for `findings.yml`.** A malformed ledger breaks routing
  silently.
- **A measured comparison, not an assumption.** Run `TESTING.md`'s scenarios with the role
  swapped and compare artifacts. Cheaper-and-wrong is not cheaper.
- **A supported mechanism.** Verify how the installed Claude Code version routes an agent to a
  non-Anthropic or local endpoint before designing around it; do not assume the `model:` field
  accepts one.

Until those are demonstrated, this file stays a roadmap. Recording it as planned rather than
current is itself a workspace rule.
