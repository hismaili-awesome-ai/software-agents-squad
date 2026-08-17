---
name: terraform-iac-conventions
description: Use when designing or specifying Terraform modules for cluster/cloud infrastructure provisioning — module structure, state, variables, and the plan-only-never-apply discipline this pipeline enforces. Covers the boundary between what Terraform owns and what Kubernetes/GitOps owns.
---

# Terraform / cloud IaC conventions

Structural idioms for Terraform when infrastructure provisioning is in scope. Cite
`developer.hashicorp.com/terraform` and the relevant cloud provider's official docs (see
`platform-team:authoritative-references`).

## The hard boundary: plan is a pipeline artifact, apply is not

**No agent in this pipeline ever runs `terraform apply` or `terraform destroy`.** Every stage
that touches Terraform (SME's spec, Implementer's changes, QA's verification) stops at
`terraform validate` and `terraform plan`. This is not a style preference — it is a hard rule
carried through every agent definition and the findings protocol (`requires_apply: true`
always routes to the human gate). Provisioning or destroying real, billable cloud
infrastructure is always a decision the human executes themselves, with the plan output in
front of them. Treat this the same as the workspace's git hard rule: prepare and show the
plan, never execute the mutating step.

## What Terraform owns vs what Kubernetes/GitOps owns

State this boundary explicitly in the architecture (it's genuinely ambiguous otherwise):
Terraform typically owns the **cluster and the cloud resources underneath it** — VPC/network,
the managed cluster control plane (EKS/GKE/AKS/etc.), node pools, IAM roles/policies, DNS
zones, managed databases or object storage the workload depends on. Kubernetes-native tooling
(Helm/Kustomize/raw manifests) and GitOps own **what runs inside the cluster** — Deployments,
Services, mesh config, RBAC scoped to namespaces. Provisioning a cluster via Terraform and then
handing off to GitOps for everything inside it is the common, recommended split; only cross
that boundary (e.g. Terraform managing an in-cluster resource via the Kubernetes/Helm
provider) with an ADR justifying why GitOps wasn't the right fit for that specific resource.

## Module structure

- One module per logical unit of infrastructure (e.g. `modules/eks-cluster`,
  `modules/vpc`), composed by a root/environment configuration — not one monolithic
  `main.tf` per environment.
- Pin provider version constraints (`required_providers` with a version constraint, not an
  unbounded range) and the Terraform core version (`required_version`) so a plan is
  reproducible across machines and time.
- Variables carry types and, where the value has real constraints, `validation` blocks
  (e.g. reject a CIDR that doesn't fit the expected range) rather than relying on the apply
  step to fail loudly.
- Mark sensitive variables/outputs `sensitive = true` (credentials, connection strings) so
  they don't leak into `plan`/`apply` console output or CI logs.

## State

- Use a **remote backend** (e.g. an object-store backend with locking) for anything beyond a
  disposable local experiment — local state is a single point of failure and cannot be shared
  safely across a team or CI. `00-preflight.md` records what backend the repo already has;
  don't introduce a second one without an ADR.
- Enable state encryption at rest and state locking; both are standard backend features and
  their absence is an Auditor finding.
- Never commit a `.tfstate` file or a `.tfvars` file containing secret values to source
  control.

## Least privilege

- The IAM role/policy Terraform provisions for a workload's cloud access should grant only
  the actions/resources that workload's spec calls for — no wildcard `Action: "*"` /
  `Resource: "*"` policies. Treat a wildcard IAM policy the same as a wildcard Kubernetes RBAC
  rule: a Critical/High Auditor finding.

## Checklist
- [ ] No `terraform apply`/`destroy` anywhere in the pipeline's own execution — plan only.
- [ ] Provider and Terraform core versions are pinned with explicit constraints.
- [ ] Sensitive variables/outputs are marked `sensitive = true`; no secret literal in `.tf`
      or `.tfvars`.
- [ ] Remote backend with state locking and encryption, unless explicitly scoped as a
      disposable local experiment.
- [ ] IAM/role policies are least-privilege, no wildcard actions/resources.
- [ ] The Terraform/Kubernetes-GitOps ownership boundary is stated, not implicit.
