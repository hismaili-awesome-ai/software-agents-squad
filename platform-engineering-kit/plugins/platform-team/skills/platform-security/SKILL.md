---
name: platform-security
description: Use when designing or reviewing security posture for Kubernetes/OpenShift workloads, service mesh, or Terraform/cloud IaC — Pod Security Standards, RBAC, NetworkPolicy, secret handling, image provenance, and IaC credential/state hygiene. Encodes the CIS/NSA-CISA-aligned defaults the team must not deviate from silently.
---

# Platform security

Security idioms for the team, spanning workload, mesh, and IaC layers. Every claim here traces
to the Kubernetes Pod Security Standards, the CIS Kubernetes Benchmark, NSA/CISA Kubernetes
Hardening Guidance, or Istio/Terraform official security documentation (see
`platform-team:authoritative-references`).

## Pod-level security (Pod Security Standards)

- Target the **Restricted** Pod Security Standard for any workload without a stated need for
  more — it requires `runAsNonRoot: true`, drops all Linux capabilities by default (`drop:
  ["ALL"]`, adding back only what's genuinely needed), forbids privilege escalation
  (`allowPrivilegeEscalation: false`), and requires a `seccompProfile` (`RuntimeDefault`).
- Set `readOnlyRootFilesystem: true` unless the workload genuinely writes to its own
  filesystem at runtime (and if it does, mount an `emptyDir`/PVC for that specific path rather
  than leaving the whole root filesystem writable).
- No `hostNetwork`, `hostPID`, `hostIPC`, or `privileged: true` without an ADR — these opt a
  workload out of the isolation the rest of this checklist assumes.

```yaml
securityContext:
  runAsNonRoot: true
  readOnlyRootFilesystem: true
  allowPrivilegeEscalation: false
  capabilities:
    drop: ["ALL"]
  seccompProfile:
    type: RuntimeDefault
```

## RBAC — least privilege

- Every `Role`/`ClusterRole` names specific `apiGroups`, `resources`, and `verbs` — never
  `resources: ["*"]` or `verbs: ["*"]` unless the subject is a genuine cluster-admin operator
  and that's an explicit, documented exception.
- Prefer namespaced `Role`/`RoleBinding` over `ClusterRole`/`ClusterRoleBinding`; a workload
  needing access in exactly one namespace should not receive cluster-wide permissions to get
  it.
- Each workload gets its own dedicated `ServiceAccount` (never the namespace's `default`
  Service Account for anything beyond the most trivial workload) with `automountServiceAccountToken:
  false` unless the workload actually calls the Kubernetes API.

## Network isolation

- Every namespace hosting a workload gets a **default-deny** `NetworkPolicy`
  (`podSelector: {}` with no ingress/egress rules) plus explicit `NetworkPolicy` objects
  allowing exactly the traffic the architecture specifies. Relying on "nothing routes there
  anyway" instead of an explicit policy is a finding.
- In a mesh-enabled cluster, `NetworkPolicy` (CNI layer) and `AuthorizationPolicy`
  (mesh layer, see `platform-team:istio-service-mesh`) are **independent controls** —
  configuring one is not a substitute for the other; defense-in-depth means both are present
  for sensitive workloads.

## Secret management

- **Never a plaintext secret value** in a `ConfigMap`, an environment-variable literal, a
  Helm `values.yaml`, a Kustomize patch, a Terraform `.tfvars`, or a test fixture — this is a
  Critical finding regardless of layer.
- Materialize secrets via an external mechanism at deploy time: External Secrets Operator
  (syncing from a vault/secret manager), Sealed Secrets (encrypted at rest, decrypted only by
  the in-cluster controller), or a CI/CD-injected value that never touches the git repository
  in plaintext (load-bearing especially under GitOps — see `platform-team:gitops-conventions`).
- Kubernetes' native `Secret` object is base64-encoded, **not encrypted**, by default; treat it
  as the *materialized target*, never as the source of truth committed to git, unless the
  cluster has encryption-at-rest configured for the `Secret` resource type at the etcd level.

## Image provenance

- No workload deploys `image: ...:latest` — pin to an immutable tag or, where the spec calls
  for reproducibility guarantees, an image digest (`image: registry/repo@sha256:...`).
- Where the target environment has an image-scanning tool available (`trivy` per
  `00-preflight.md`), scan the image referenced before recommending it for a
  security-sensitive workload and flag any Critical/High CVE finding.

## Cloud IaC security (when Terraform is in scope)

- No hardcoded cloud credentials/access keys anywhere in `.tf`/`.tfvars` — use the provider's
  ambient credential mechanism (instance profile, workload identity, environment-injected
  short-lived credentials) instead.
- IAM roles/policies Terraform provisions follow the same least-privilege rule as Kubernetes
  RBAC above — no wildcard actions/resources without a documented exception.
- Terraform state, if it will ever contain a sensitive value (it usually does — connection
  strings, generated passwords), must live in a backend with encryption at rest (see
  `platform-team:terraform-iac-conventions`).

## Checklist
- [ ] Every container's `securityContext` targets Pod Security Standard "Restricted" (or an
      ADR justifies the exception).
- [ ] No RBAC rule uses a wildcard verb/resource; ServiceAccounts are dedicated and
      auto-mount is off unless the workload calls the API.
- [ ] Every namespace has a default-deny NetworkPolicy plus explicit allows.
- [ ] No plaintext secret value anywhere in any manifest, chart value, or IaC file.
- [ ] No `:latest` image tag on a production-bound workload.
- [ ] No hardcoded cloud credential; IAM policies are least-privilege; Terraform state is
      encrypted at rest.
