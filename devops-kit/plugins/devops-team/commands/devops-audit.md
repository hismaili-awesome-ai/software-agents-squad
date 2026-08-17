---
description: Run only the devops-auditor against existing CI/CD, containerization, release, or observability artifacts the user points at, producing a security/design audit report with authoritative citations. Use for a standalone review without running the full pipeline.
---

# /devops-audit

Audit existing devops artifacts — no spec, design, or implementation stage. Delegate to the
**devops-auditor** agent.

**Target:** $ARGUMENTS
(a path, workflow file, Dockerfile, or observability config the user wants audited; if empty,
ask what to audit.)

## Steps

1. Resolve the target into concrete files/paths (CI workflow file(s), `Dockerfile`, release
   script, alert-rule config).
2. Dispatch **devops-auditor** with that as its input. Instruct it to write its report to
   `docs/pipeline/<target-or-adhoc>/05-audit-report.md`, or, for a loose snippet with no
   project, to return the findings inline.
3. The auditor must, per its mandate: enumerate findings by severity
   (Critical/High/Medium/Low), cite the job/step + file path (and line, for YAML/Dockerfile)
   for each, attach an **authoritative citation** (OWASP CI/CD Security Top 10, SLSA, the CIS
   Docker Benchmark, or official GitHub Actions/GitLab CI security-hardening docs) per finding,
   and give a one-line fix. It covers CI/CD supply-chain security (job permissions, pinned
   actions, secret hygiene), container/image security (base-image pinning, non-root, signing,
   vulnerability scanning), release/promotion safety (gate matches the design, rollback
   trigger defined), observability/incident-response hygiene (actionable alerts, runbooks),
   and design (CI-owns vs platform-team-owns boundary, DRY/YAGNI).

## Rules

- **Do not fix the artifacts** — this command only reports findings.
- **Never commit/stage. Never trigger a real workflow run, publish an image, or invoke a
  deploy CLI** — the auditor reads files; it does not touch a live pipeline or registry.
- Every finding is evidence-backed (job/step + path) and citation-backed; no blog citations.

## Output

Report the audit path (or inline findings), the severity counts, and the blocking-issue count.
