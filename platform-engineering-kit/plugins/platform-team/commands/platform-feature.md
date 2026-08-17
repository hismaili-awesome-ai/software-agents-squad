---
description: Orchestrate the full platform-team pipeline (Preflight → Specifier → Architect → SME → Implementer → QA → Auditor) to build cloud-native platform infrastructure, with mandatory stops for architectural open questions and for anything requiring terraform apply, and strict per-stage handoff artifacts.
---

# /platform-feature

Build the feature described below by running the **platform-team** pipeline end to end, as the
main session orchestrating eight subagents. Do the coordination yourself; delegate each stage
to its agent.

**Feature request:** $ARGUMENTS

## Non-negotiable rules (from CLAUDE.md and this kit's own hard rules)

- **Never `git add`/`commit`/`push`.** Leave everything in the working tree for the owner to
  review. (Hard rule #1.)
- **Never run `terraform apply` or `terraform destroy`, at any stage, for any reason.**
  Provisioning or destroying real cloud infrastructure is always executed by the human,
  outside this pipeline, after reviewing the plan.
- **Never apply/delete against a cluster context `00-preflight.md` classifies `unknown`.**
  Live verification only runs against a `local-ephemeral` context or a throwaway cluster QA
  creates and tears down itself.
- **Minimal context per stage.** Pass each subagent ONLY its single input artifact (path), not
  the whole conversation or repo. (Principle #2.)
- **No comment pollution / no "AI-generated" comments** in manifests/HCL. (Hard rule #2/#3,
  principle #4.)
- **Authoritative sources only** for any claim; the Architect and Auditor cite official docs,
  CIS Benchmarks, and NSA/CISA guidance. (Principle #3/#8.)

## Setup

1. Derive a short kebab-case `<feature>` slug from the request.
2. Create the pipeline directory **in the target project**: `docs/pipeline/<feature>/` (and
   `docs/pipeline/<feature>/adr/`).
3. Announce the plan and the artifact paths before dispatching.

## Pipeline (run in order)

Dispatch each stage to its agent with only the stated input. After each stage, briefly report
the artifact path produced before moving on.

0. **platform-preflight** — input: the target repo + the `<feature>` slug. Output:
   `docs/pipeline/<feature>/00-preflight.md` (CLI/toolchain, packaging convention, mesh,
   GitOps tool, and — critically — the cluster context safety classification). Run this
   FIRST. **If the context classification is `unknown`, surface that to the user before
   continuing** so they know live verification will be skipped or routed to a throwaway
   cluster later, not silently attempted against their real context.
1. **platform-specifier** — input: the feature request text. Output:
   `docs/pipeline/<feature>/01-spec.md`.
2. **platform-architect** — input: `01-spec.md` + `00-preflight.md`. Output:
   `02-architecture.md`, `adr/ADR-NNNN-*.md`, `02-open-questions.md`.
   - **STOP HERE if `02-open-questions.md` is non-empty.** Surface the open questions to the
     user verbatim and wait for answers (typical opens: cloud provider, whether cluster
     provisioning is in scope, multi-tenancy model, mTLS mode, ingress mechanism, GitOps tool).
     Do NOT let the architect guess. Once the user answers, resume: re-run the architect with
     the answers so it finalizes `02-architecture.md` and the ADRs.
3. **platform-sme** — input: `02-architecture.md` (+ its ADRs) + `00-preflight.md`. Output:
   `03-tech-spec.md`.
4. **platform-implementer** — input: `03-tech-spec.md` **and** `00-preflight.md`. Output:
   manifests/charts/Terraform/GitOps artifacts + policy/schema checks (validation-first). No
   apply, no plan-apply confusion, no comment pollution.
5. **platform-qa** — input: `01-spec.md`, `02-architecture.md`, `03-tech-spec.md`,
   `00-preflight.md`, and the produced artifacts. Output: `04-qa-report.md` (static
   validation, Terraform plan summary, dry-run, gated live verification) **and** structured
   records appended to `findings.yml`.
6. **platform-auditor** — input: the artifacts (+ spec/design for context). Output:
   `05-audit-report.md` (severity counts, CIS/NSA-CISA-cited findings) **and** structured
   records appended to `findings.yml`.

If `findings.yml` has open items after stages 5–6 (or any stage returned an escalation), run
the **Remediation loop** below before the final summary.

## Remediation loop (feedback routing)

Runs when `findings.yml` has open items after QA/Auditor, or whenever any agent returns an
escalation. The router decides *what* goes *where*; you dispatch. Follow the
`platform-team:platform-findings-protocol` contract.

1. **Triage.** Dispatch **platform-triage** — input: `findings.yml`. Output:
   `06-remediation-plan.md` (human-gate items, ordered auto-cascade, escalated items).
2. **Human gate.** Surface every "Needs a human decision" item to the user verbatim, with the
   proposed ADR, and STOP for their answer. This includes every item with `requires_apply:
   true` — those are never auto-cascaded, full stop; the human reviews the plan and runs the
   apply themselves, outside this pipeline, if they choose to. Feed non-apply answers to the
   proposed owner (usually the Architect) to finalize the ADR.
3. **Execute the auto-cascade in order (upstream-first).** For each work item, dispatch its
   proposed owner with ONLY the finding + the artifact it must touch. The owner ACCEPTS (does
   the work) or REASSIGNS up with a reason — if reassigned, re-run triage/dispatch for the new
   owner (max **3 up-hops** per finding, then escalate to the user).
4. **Cascade down.** An accepted upstream fix flows down: Architect → SME → Implementer (fix
   **+ non-regression policy/schema check**) → QA.
5. **Re-verify the changed surface only.** QA re-runs the affected static/dry-run checks
   (live verification only if the finding specifically requires it and the safety gate still
   allows it); the Auditor re-audits only touched artifacts. Do **not** re-run the whole
   validation suite or a full audit. Mark verified findings `closed` in `findings.yml`.
6. **Guardrails.** Stop and surface to the user when: a finding recurs after `verified`
   (convergence failure), the up-hop cap is hit, or the loop has run **3 iterations** without
   reaching zero open non-gated findings. Never loop silently.

The loop ends when `findings.yml` has no open non-gated findings (or the user accepts the
remainder). Nothing is ever committed, applied, or `terraform apply`'d.

## Final summary

When the pipeline completes, print:

- The list of artifacts produced (full paths), including `00-preflight.md`, `findings.yml`,
  and (if the loop ran) `06-remediation-plan.md`.
- The context classification and which live-verification path QA took (or why it was
  skipped).
- The **QA verdict** (PASS/FAIL) and violation count.
- The **audit severity counts** (Critical/High/Medium/Low) and any blocking issues.
- The **remediation outcome**: findings opened / closed / escalated, and iterations run.
- Any pending `terraform plan` awaiting a human-run `apply`, called out explicitly.
- A one-line reminder that nothing was committed or applied, and the changes await the
  owner's review.
