---
name: release-strategies
description: Use when designing or specifying how a release is promoted and rolled out — rolling, blue-green, canary, or feature-flag strategies — from the CI/CD pipeline-orchestration perspective. The underlying Kubernetes/Terraform resources that implement progressive delivery (Argo Rollouts/Flagger CRDs, load-balancer weighting) are platform-team's domain; this skill covers the promotion gate, rollback trigger, and pipeline-level orchestration around them.
---

# Release strategies

Promotion and rollout idioms for the delivery pipeline. Cite Argo Rollouts/Flagger
documentation for controller semantics and Google's SRE material for the risk reasoning behind
each strategy (see `devops-team:authoritative-references`). This skill designs the *trigger and
gate*, not the manifests — the resources a canary/blue-green rollout actually runs on belong to
`platform-team`.

## Choosing a strategy

| Strategy | Rollback cost | Traffic control granularity | When to choose |
|---|---|---|---|
| Rolling update | Redeploy previous version (slow) | None — all-or-nothing per replica batch | Low-risk changes, no live-traffic-shaping need |
| Blue-green | Instant (flip routing back) | Binary (0% or 100% to new version) | Changes needing an instant, clean rollback; double the running capacity during cutover |
| Canary | Instant (halt promotion, shift traffic back) | Fine-grained (weighted % shift over time) | Higher-risk changes where a partial-traffic health signal should gate full rollout |
| Feature flag | Instant (flip the flag) | Per-user/per-cohort, independent of deploy | Decoupling "deployed" from "enabled"; safest for anything needing a business, not just technical, rollback |

Name the choice as an ADR — this is exactly the kind of decision the Architect owns and cites
trade-offs for, not a silent default.

## The promotion gate

Whatever strategy is chosen, the pipeline needs an explicit, automatable gate condition between
"deployed to the target" and "fully promoted":

- **Health-check gate** — a canary step is only promoted if a named health signal (error rate,
  latency percentile, a synthetic smoke test) stays within a stated threshold for a stated
  duration. Define the metric, threshold, and duration explicitly in the tech spec — "looks
  healthy" is not a gate condition.
- **Manual-approval gate** — a human reviews the canary/staging result and approves promotion.
  State when this is required (e.g. any change to a payment-critical path) vs when the
  automated health-check gate is sufficient.
- **Time-boxed gate** — a canary or blue-green cutover that isn't promoted or rolled back
  within a stated window escalates to a human rather than sitting in limbo indefinitely.

## Rollback trigger

Define the rollback condition with the same rigor as the promotion gate — a strategy without a
stated rollback trigger is not actually safer than a plain rolling update, it just looks safer:

- **Automated rollback** — the same health-check signal that gates promotion also triggers an
  automatic rollback if it degrades *after* a promotion, not just before it.
- **Rollback mechanism** matches the strategy: blue-green flips routing back to the prior
  color; canary scales the new version's weight back to 0; a rolling update redeploys the
  previous image tag/digest. State which, explicitly, per strategy.

## Feature flags as a decoupling layer

- A feature flag lets "deployed" (code is running in production) and "enabled" (users see the
  behavior) be independent events — the safest posture for anything with a business (not just
  technical) blast radius, because rollback is a flag flip with no redeploy.
- Flags are not a substitute for the deploy-time gates above; a flagged feature can still ship
  inside a canary/blue-green rollout, gated the same way. Retire flags after full rollout — a
  permanent flag is dead-code risk and a design smell (YAGNI), not a feature.

## What this pipeline does vs what platform-team does

This kit's Implementer produces the CI job that *triggers* a promotion/rollback decision and
the observability wiring that *feeds* the health-check gate. It does not author the
`Rollout`/`Canary` CRD, the service-mesh traffic-split resource, or any other Kubernetes/
Terraform object that *executes* the traffic shift — those are `platform-team`'s deliverable.
State this boundary explicitly in the tech spec whenever a feature's release strategy would
otherwise blur it.

## Checklist
- [ ] The release strategy is named as an ADR with cited trade-offs, not a silent default.
- [ ] The promotion gate's metric, threshold, and duration (or manual-approval condition) are
      stated explicitly.
- [ ] A rollback trigger and mechanism are defined, matched to the chosen strategy.
- [ ] Any feature flag has a stated retirement condition.
- [ ] The manifest/CRD-authorship boundary with platform-team is stated, not blurred.
