---
name: istio-service-mesh
description: Use when designing or reviewing traffic management (VirtualService/DestinationRule/Gateway) or mesh security (PeerAuthentication/AuthorizationPolicy, mTLS) for an Istio service mesh. Covers canary/blue-green traffic shifting and the mesh-security defaults the team must not deviate from silently.
---

# Istio / service mesh

Traffic-management and mesh-security idioms. Cite `istio.io/latest/docs` (see
`platform-team:authoritative-references`). Deep mTLS/authorization hardening judgment is the
Auditor's job via `platform-team:platform-security`; this skill covers correct configuration
shape.

## Sidecar injection

- Enable injection at the namespace level (`istio-injection: enabled` label, or the revision
  label `istio.io/rev: <rev>` for canary control-plane upgrades) rather than per-Pod
  annotations, so every workload in a mesh-managed namespace is covered without relying on
  each manifest remembering the annotation.

## Traffic management

- `Gateway` — the mesh-edge entry point (L4/L6 listener config: ports, TLS, hosts). Pair with
  a `VirtualService` bound to it for L7 routing rules.
- `VirtualService` — routing rules (host/path/header match → destination + subset), retries,
  timeouts, fault injection for testing. Keep routing rules declarative and traceable to an
  FR/NFR (e.g. "10% of traffic to `v2`" maps to a canary NFR).
- `DestinationRule` — defines subsets (by label, e.g. `version: v1`/`version: v2`) and traffic
  policy (load balancing, connection pool, outlier detection/circuit breaking) for a
  destination. A `VirtualService` subset reference requires a matching `DestinationRule`
  subset to exist — a mismatch here is a common, silent misconfiguration; QA's
  `istioctl analyze` step is what catches it.
- Canary/blue-green: shift traffic by weight in the `VirtualService` (canary) or by flipping
  the active subset (blue/green). State the strategy explicitly in the tech spec — don't
  leave weights unspecified.

## Mesh security

- **mTLS mode** — set via `PeerAuthentication`. `STRICT` requires mTLS for all traffic to the
  workload (recommended default per Istio's security guidance for any namespace handling
  sensitive traffic); `PERMISSIVE` accepts both plaintext and mTLS (useful only transitionally
  while migrating a workload into the mesh). Never leave a production-bound namespace on
  `PERMISSIVE` as a final state — that's an Auditor finding.
- **Authorization** — `AuthorizationPolicy` controls which principals/namespaces/methods may
  reach a workload. Default posture for a namespace handling sensitive data: a deny-by-default
  `AuthorizationPolicy` (empty `spec` with `action: DENY` and no rules, or an explicit `ALLOW`
  list) rather than relying on network reachability alone — this is the mesh-layer half of
  defense-in-depth (paired with `NetworkPolicy` at the CNI layer, per
  `platform-team:platform-security`; they are independent controls, not substitutes for each
  other).
- Root/intermediate CA rotation and multi-cluster trust are architecture-level decisions
  (ADR-worthy); this skill assumes the mesh's CA is already established per the cluster's
  Istio installation.

## Observability

- Istio's sidecar emits standard telemetry (metrics, access logs, distributed traces) without
  application changes when the mesh's telemetry API (`Telemetry` resource) or the older
  `MeshConfig` default is configured for it — verify what the target cluster already has
  configured via `00-preflight.md`/cluster inspection rather than assuming.

## Checklist
- [ ] Every mesh-managed namespace has injection enabled at the namespace level.
- [ ] Every `VirtualService` subset reference has a matching `DestinationRule` subset.
- [ ] `PeerAuthentication` mode is `STRICT` for any namespace handling sensitive traffic
      (or the ADR explicitly justifies `PERMISSIVE` as a transitional state with an end date).
- [ ] An `AuthorizationPolicy` exists for sensitive workloads — not network reachability alone.
- [ ] `istioctl analyze` reports no errors before QA hands off.
