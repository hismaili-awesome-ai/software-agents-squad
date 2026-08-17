---
name: kubernetes-conventions
description: Use when structuring, reviewing, or specifying Kubernetes workloads, services, configuration, or resource governance. Encodes the workload-shape, labeling, resource-limit, and packaging idioms the whole team must follow, regardless of packaging tool (Helm/Kustomize/raw manifests).
---

# Kubernetes conventions

Authoritative baseline for how a Kubernetes workload is structured in this workspace. Cite
`kubernetes.io/docs` when a downstream artifact needs a source (see
`platform-team:authoritative-references`).

## Workload shape

- Prefer `Deployment` for stateless workloads, `StatefulSet` only when identity/ordered
  storage is genuinely needed, `Job`/`CronJob` for run-to-completion work. Never run a bare
  `Pod` outside of debugging.
- Every container declares `resources.requests` and `resources.limits` for CPU and memory.
  An unbounded workload starves its neighbors and is a QA/Audit finding.
- Every container in a long-running workload declares a `readinessProbe` and a
  `livenessProbe` (and a `startupProbe` for slow-starting apps) — without them, rollouts and
  self-healing can't tell "started" from "ready."
- Set `PodDisruptionBudget` for anything with an availability NFR, so voluntary disruptions
  (node drains, cluster upgrades) respect the minimum replica count.
- Pin container images by tag at minimum; pin by digest wherever the spec asks for
  reproducibility guarantees. Never deploy `:latest`.

## Labels and selectors

Use the Kubernetes-recommended common labels so tooling (dashboards, `kubectl get -l`,
GitOps controllers) works uniformly across every resource this team produces:

```yaml
metadata:
  labels:
    app.kubernetes.io/name: payments-api
    app.kubernetes.io/instance: payments-api-prod
    app.kubernetes.io/version: "1.4.2"
    app.kubernetes.io/component: backend
    app.kubernetes.io/part-of: payments-platform
    app.kubernetes.io/managed-by: argocd
```

A `Deployment`'s `spec.selector.matchLabels` must be a stable subset of its Pod template's
labels and must never change after creation (selectors are immutable) — get them right the
first time.

## Configuration and secrets

- Externalize configuration via `ConfigMap` for non-sensitive values.
- **Never put a secret value in a `ConfigMap`, an env literal, or a Helm `values.yaml`.**
  Reference an external secret mechanism (see `platform-team:platform-security`) that
  materializes a native `Secret` at deploy time; the manifest holds a reference, not a value.
- Mount configuration as environment variables for small scalar values, as a projected volume
  for file-shaped configuration (certs, larger config files).

## Resource governance

- Namespaces that host tenant workloads get a `ResourceQuota` (aggregate CPU/memory/object
  counts) and a `LimitRange` (default requests/limits so an omission doesn't go unbounded).
- Use `HorizontalPodAutoscaler` for workloads with a stated scaling NFR; target a metric that
  reflects actual load (CPU/memory as a floor, custom/external metrics — e.g. via KEDA — when
  the NFR is about queue depth or request rate).

## Packaging: Helm, Kustomize, or raw manifests

Follow whatever `00-preflight.md` detected as already in use in the target repo — do not
introduce a second packaging tool alongside an existing one without an ADR justifying it.

- **Helm** — one chart per deployable unit; parameterize what genuinely varies per
  environment (`values.yaml` + environment-specific value files), not everything. Use
  `helm lint` and `helm template | kubeconform` before any install.
- **Kustomize** — a `base/` with the environment-agnostic resources, `overlays/<env>/` with
  only the diffs (replica counts, resource limits, env-specific ConfigMap values). Avoid
  patching what you could parameterize in the base instead.
- **Raw manifests** — acceptable for very small footprints; still apply the label/probe/
  resource-limit conventions above. Prefer moving to Helm or Kustomize once more than one
  environment exists, to avoid copy-pasted drift.

## Multi-tenancy and isolation

- Default posture: **namespace-per-team or namespace-per-workload**, each with its own
  `ResourceQuota`, `NetworkPolicy` (default-deny + explicit allows — see
  `platform-team:platform-security`), and RBAC scoped to that namespace.
- Do not grant a workload's `ServiceAccount` permissions beyond what it needs in its own
  namespace unless the spec explicitly calls for cross-namespace or cluster-scoped access —
  and if it does, that's worth an ADR.

## Checklist
- [ ] Every container has resource requests/limits and readiness/liveness probes.
- [ ] Labels follow the `app.kubernetes.io/*` common-label set; selectors are stable.
- [ ] No secret value appears in a ConfigMap, env literal, or values file.
- [ ] Namespace has a ResourceQuota/LimitRange if it's a shared/tenant namespace.
- [ ] The repo's existing packaging convention is followed, not duplicated.
- [ ] No image is pinned to `:latest`.
