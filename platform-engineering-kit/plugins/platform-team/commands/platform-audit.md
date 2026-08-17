---
description: Run only the platform-auditor against existing Kubernetes/OpenShift/Istio/Terraform/GitOps artifacts the user points at, producing a security/design audit report with authoritative citations. Use for a standalone review without running the full pipeline.
---

# /platform-audit

Audit existing platform artifacts — no spec, design, or implementation stage. Delegate to the
**platform-auditor** agent.

**Target:** $ARGUMENTS
(a path, chart, manifest directory, or Terraform module the user wants audited; if empty, ask
what to audit.)

## Steps

1. Resolve the target into concrete files/paths (manifests, Helm chart, Kustomize overlay,
   Terraform module, GitOps `Application`/`Kustomization` CR).
2. Dispatch **platform-auditor** with that as its input. Instruct it to write its report to
   `docs/pipeline/<target-or-adhoc>/05-audit-report.md`, or, for a loose snippet with no
   project, to return the findings inline.
3. The auditor must, per its mandate: enumerate findings by severity
   (Critical/High/Medium/Low), cite the resource + file path (and line, for HCL/YAML) for
   each, attach an **authoritative citation** (CIS Kubernetes Benchmark, NSA/CISA Hardening
   Guidance, Kubernetes Pod Security Standards, or official Kubernetes/Istio/OpenShift/
   Terraform docs) per finding, and give a one-line fix. It covers Kubernetes/OpenShift
   security (Pod Security Standards, RBAC, NetworkPolicy, secrets, image provenance), mesh
   security (mTLS mode, AuthorizationPolicy coverage), Terraform/cloud IaC hygiene (no
   hardcoded credentials, least-privilege IAM, encrypted state), and design (separation of
   concerns, DRY/YAGNI, GitOps declarative-only discipline).

## Rules

- **Do not fix the artifacts** — this command only reports findings.
- **Never commit/stage. Never apply, plan-apply, or otherwise mutate a cluster or cloud
  account** — the auditor reads files; it does not touch live infrastructure.
- Every finding is evidence-backed (resource + path) and citation-backed; no blog citations.

## Output

Report the audit path (or inline findings), the severity counts, and the blocking-issue count.
