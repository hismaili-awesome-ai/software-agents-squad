---
name: platform-testing
description: Use when writing or reviewing validation for platform artifacts, or when following the validation-first workflow for infrastructure-as-code. Covers policy-as-code (conftest/OPA), schema validation (kubeconform), and the ephemeral-cluster live-verification workflow QA uses.
---

# Platform testing (policy-as-code and live verification)

The infrastructure-as-code analog of TDD: write the check that encodes a requirement before —
or alongside — the resource that must satisfy it, so a regression is caught mechanically
rather than by re-reading YAML/HCL.

## Tier 1 — schema validation

Confirms a manifest is *structurally* valid against the Kubernetes/CRD OpenAPI schema, before
asking whether it's a *good* manifest.

```bash
kubeconform -strict -summary -kubernetes-version 1.29.0 deploy/**/*.yaml
```

`-strict` rejects unknown fields (catches typos in field names that `kubectl apply` would
otherwise silently ignore or reject at apply time). Point `-kubernetes-version` at the version
`00-preflight.md` recorded, not a default — schemas change across versions.

## Tier 2 — policy-as-code

Encodes organizational rules ("every Deployment must set resource limits", "no
ClusterRoleBinding to `cluster-admin` outside namespace `platform-admin`") as executable Rego
policy, checked against rendered manifests.

```rego
package main

deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  not container.resources.limits
  msg := sprintf("container %s has no resource limits", [container.name])
}
```

```bash
conftest test deploy/rendered/*.yaml --policy policy/
```

Write the Rego rule *before* the manifest when a policy-as-code check is part of the tech
spec's validation plan — this is what "test-first" means in this domain: the rule exists and
fails against nothing (or against a prior, non-conforming draft) before the conforming
manifest is written to satisfy it.

## Tier 3 — Terraform validate/plan

```bash
terraform -chdir=infra/terraform/<feature> validate
terraform -chdir=infra/terraform/<feature> plan -out=tfplan
```

Both are read-only. `validate` checks syntax/internal consistency; `plan` shows exactly what
would change without changing anything. Per `platform-team:terraform-iac-conventions`, no
stage ever runs the corresponding `apply`.

## Tier 4 — server-side dry-run

```bash
kubectl apply --dry-run=server -f deploy/rendered/
```
Runs the request through the API server's validation and admission webhooks (including any
`ValidatingAdmissionPolicy`/OPA Gatekeeper/Kyverno constraints the cluster enforces) without
persisting anything. Safe against any reachable cluster regardless of context classification,
because it mutates no cluster state.

## Tier 5 — live verification (ephemeral only)

The only tier that mutates cluster state, and therefore the only one gated by
`00-preflight.md`'s context classification (see `platform-team:platform-findings-protocol`
and the `platform-qa` agent for the exact gate). When it's safe to run:

```bash
kubectl apply -f deploy/rendered/ -n <feature>-verify
kubectl rollout status deployment/<name> -n <feature>-verify --timeout=120s
kubectl get pods -n <feature>-verify   # confirm Ready, not just Running
istioctl analyze -n <feature>-verify   # if a mesh is in scope
kubectl delete namespace <feature>-verify   # always tear down what was created
```

For a `kind`/`k3d`-created throwaway cluster instead of an existing `local-ephemeral` context,
wrap the same steps with cluster creation/deletion:

```bash
kind create cluster --name <feature>-verify
# ... apply + verify as above, using --context kind-<feature>-verify ...
kind delete cluster --name <feature>-verify
```

Always tear down — a leaked verification namespace or cluster is itself a finding-worthy leak,
and leaves cost/attack-surface behind.

## Checklist
- [ ] Schema validation (`kubeconform`) run at the version `00-preflight.md` detected.
- [ ] Every policy-as-code rule in the tech spec's validation plan has a corresponding Rego
      check, written before or alongside the manifest it constrains.
- [ ] Terraform validate/plan run and recorded; no apply anywhere.
- [ ] Server-side dry-run run against the current context regardless of its classification.
- [ ] Live verification, if it ran, tore down everything it created.
