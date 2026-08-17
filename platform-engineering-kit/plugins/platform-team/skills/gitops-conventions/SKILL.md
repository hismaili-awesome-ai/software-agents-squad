---
name: gitops-conventions
description: Use when wiring a feature's manifests/chart into an ArgoCD or Flux GitOps delivery pipeline. Covers Application/Kustomization CR shape, sync policy, and the declarative-only discipline that keeps GitOps auditable.
---

# GitOps conventions

Delivery-wiring idioms for ArgoCD/Flux. Cite `argo-cd.readthedocs.io` or `fluxcd.io/flux`
(see `platform-team:authoritative-references`).

## The core discipline: declarative and git-sourced, no imperative steps

GitOps's entire value is that cluster state is a deterministic function of what's committed to
a git repository, reconciled continuously by a controller. A feature's GitOps wiring must not
introduce an imperative step (a one-off `kubectl apply`, a manual `helm upgrade` outside the
controller's reconciliation) as part of its normal delivery path — if a manual step is
genuinely required, it belongs in a runbook, not in the GitOps-managed path, and the
architecture should say so explicitly.

## ArgoCD

- One `Application` CR per deployable unit, pointing at the path/chart in the source repo and
  the target cluster/namespace. `spec.source` (repo, path/chart, targetRevision) and
  `spec.destination` (server, namespace) are the load-bearing fields.
- **Sync policy** is a deliberate choice, not a default: `automated` (with `prune: true` and
  `selfHeal: true`) gives full GitOps convergence but means a bad commit auto-deploys; manual
  sync trades convergence speed for a human gate before rollout. State which the architecture
  intends and why — production workloads commonly want automated sync from a *promoted*
  branch/tag rather than manual sync from `main`, so the gate lives in the promotion step, not
  in ArgoCD itself.
- Use `ApplicationSet` when the same shape needs to fan out across multiple
  clusters/environments from one template, rather than hand-duplicating `Application` CRs per
  environment.

## Flux

- A `GitRepository` (or `OCIRepository`/`HelmRepository`) source feeds a `Kustomization` (for
  plain manifests/Kustomize) or a `HelmRelease` (for Helm charts). Set
  `spec.interval` deliberately — too short adds reconciliation load, too long delays
  convergence after a commit.
- `Kustomization`'s `prune: true` removes resources that were removed from source — enable it
  so drift correction is complete, not partial.

## What the Implementer wires vs what already exists

Per `00-preflight.md`'s GitOps-tool detection: if the target repo already has ArgoCD or Flux
installed and a convention for `Application`/`Kustomization` CRs, extend that convention —
don't introduce a second GitOps tool or a divergent CR layout. If neither is present and the
architecture put GitOps in scope, the SME's tech spec proposes one convention and marks it
`[ASSUMPTION]` for the first feature to use it.

## Secrets under GitOps

Since the git repository is the source of truth, a plaintext secret committed there is
permanently in history, not just in the live cluster — this makes the "never a plaintext
secret in a manifest" rule (see `platform-team:platform-security`) even more load-bearing
under GitOps than in a one-off `kubectl apply` workflow. Use a GitOps-compatible secret
mechanism (External Secrets Operator syncing from a vault, or a sealed/encrypted-at-rest
representation like Sealed Secrets/SOPS) so what's committed is never the plaintext value.

## Checklist
- [ ] No imperative step is required for normal delivery of this feature.
- [ ] Sync/reconciliation policy (automated vs manual, prune, self-heal) is a stated decision.
- [ ] The feature extends the repo's existing GitOps tool/convention rather than introducing
      a second one, unless an ADR justifies the change.
- [ ] No plaintext secret value is committed anywhere in the GitOps-managed path.
