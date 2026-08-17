---
name: openshift-conventions
description: Use when a target platform is OpenShift rather than vanilla Kubernetes — Routes vs Ingress, Security Context Constraints, ImageStreams/BuildConfigs, and Projects. Encodes where OpenShift idioms diverge from the kubernetes-conventions baseline.
---

# OpenShift conventions

OpenShift is a Kubernetes distribution — everything in `platform-team:kubernetes-conventions`
still applies. This skill covers where OpenShift adds or replaces primitives. Cite
`docs.openshift.com` (see `platform-team:authoritative-references`).

## Detecting OpenShift vs vanilla Kubernetes

Trust `00-preflight.md`'s `Target platform` fact rather than re-probing. If `oc` is present
and preferred, use it — it is a superset of `kubectl` and understands OpenShift-only kinds.

## Routes vs Ingress vs Gateway API

- OpenShift's native external-exposure object is `Route` (`route.openshift.io/v1`), not
  `Ingress`. A `Route` supports TLS termination modes (`edge`, `passthrough`, `reencrypt`) and
  integrates with the cluster's default router without an Ingress controller add-on.
- `Ingress` objects also work on OpenShift (translated to a Route internally), and the
  **Gateway API** is the forward-looking, portable choice when the design needs to stay
  Kubernetes-distribution-agnostic or needs L7 routing richer than `Route` supports (e.g.
  fine-grained traffic splitting outside a mesh).
- Pick one deliberately and record it as an ADR when the choice isn't forced by what's
  already in the cluster: `Route` for OpenShift-idiomatic simplicity, `Ingress`/Gateway API
  for portability across distributions or richer routing needs.

## Security Context Constraints (SCC) vs Pod Security Standards

- OpenShift enforces **SCCs** (`security.openshift.io/v1`) in addition to (on newer versions,
  layered with) Kubernetes Pod Security Standards. The default `restricted` (or
  `restricted-v2`) SCC denies `runAsUser: 0`, host namespaces, and privileged containers by
  default — do not request a more permissive SCC (`anyuid`, `privileged`) unless the workload
  genuinely requires it, and treat any such request as a finding worth an ADR.
- A container image that hardcodes a specific non-root UID may fail under `restricted` SCC's
  arbitrary-UID assignment; prefer images that tolerate an arbitrary assigned UID (group 0,
  writable-by-group file permissions) per OpenShift's guidance for this exact pattern, rather
  than requesting a more permissive SCC to work around it.

## ImageStreams and BuildConfigs

- `ImageStream` gives OpenShift a mutable pointer to image tags with built-in change
  triggers (a `Deployment`/`DeploymentConfig` can redeploy automatically when the stream's
  tag moves) and internal registry integration.
- `BuildConfig` defines an in-cluster build (S2I, Docker, or custom strategy). Whether to use
  cluster-native builds vs an external CI pipeline that pushes directly to a registry is an
  architectural choice — record it as an ADR; don't default to one silently, since it affects
  the GitOps/CI boundary.
- Prefer plain `Deployment` over the legacy OpenShift-specific `DeploymentConfig` for new
  workloads — `Deployment` is the portable, upstream-Kubernetes-native primitive and is
  fully supported on OpenShift; `DeploymentConfig` predates it and does not exist outside
  OpenShift.

## Projects vs Namespaces

- An OpenShift `Project` is a `Namespace` with additional annotations and a self-service
  provisioning workflow (`oc new-project`); RBAC, ResourceQuota, and NetworkPolicy from
  `platform-team:kubernetes-conventions` and `platform-team:platform-security` apply
  identically. Provision with `oc new-project` (or the `Project` request object) rather than
  a bare `Namespace` when self-service project templates/quotas are part of the platform's
  onboarding flow.

## Checklist
- [ ] `00-preflight.md` confirms OpenShift before any OpenShift-specific resource is used.
- [ ] Route/Ingress/Gateway API choice is deliberate, not defaulted.
- [ ] No SCC more permissive than `restricted`/`restricted-v2` without an ADR justifying it.
- [ ] New workloads use `Deployment`, not `DeploymentConfig`, unless there's a stated reason.
- [ ] Build/image strategy (ImageStream+BuildConfig vs external CI) is a recorded decision.
