---
description: Orchestrate the full devops-team pipeline (Preflight → Specifier → Architect → SME → Implementer → QA → Auditor) to build a CI/CD, containerization, release, or observability feature, with mandatory stops for architectural open questions and for anything requiring a real publish/deploy, and strict per-stage handoff artifacts.
---

# /devops-feature

Build the feature described below by running the **devops-team** pipeline end to end, as the
main session orchestrating eight subagents. Do the coordination yourself; delegate each stage
to its agent.

**Feature request:** $ARGUMENTS

## Non-negotiable rules (from CLAUDE.md and this kit's own hard rules)

- **Never `git add`/`commit`/`push`.** Leave everything in the working tree for the owner to
  review. (Hard rule #1.)
- **Never trigger a real CI workflow run, publish an image/artifact to a real/non-ephemeral
  registry, or enable a workflow that would deploy to a non-ephemeral environment, at any
  stage, for any reason.** Doing so is always executed by the human, outside this pipeline,
  after reviewing what the pipeline would do.
- **Never run live verification against an environment `00-preflight.md` classifies
  `unknown`.** Live verification only runs against an `ephemeral-sandbox` target.
- **Minimal context per stage.** Pass each subagent ONLY its single input artifact (path), not
  the whole conversation or repo. (Principle #2.)
- **No comment pollution / no "AI-generated" comments** in workflow files/Dockerfiles. (Hard
  rule #2/#3, principle #4.)
- **Authoritative sources only** for any claim; the Architect and Auditor cite official CI
  platform docs, SLSA, sigstore/cosign, the CIS Docker Benchmark, and SRE material. (Principle
  #3/#8.)
- **Stay inside this kit's domain boundary.** If the feature's deploy target is Kubernetes/
  Terraform-manifest work, this pipeline stops at "produce the validated, signed artifact and
  the CI job that would trigger the deploy" — authoring the manifests/modules themselves is
  `platform-team`'s job. Say so explicitly rather than drifting into it.

## Setup

1. Derive a short kebab-case `<feature>` slug from the request.
2. Create the pipeline directory **in the target project**: `docs/pipeline/<feature>/` (and
   `docs/pipeline/<feature>/adr/`).
3. Announce the plan and the artifact paths before dispatching.

## Pipeline (run in order)

Dispatch each stage to its agent with only the stated input. After each stage, briefly report
the artifact path produced before moving on.

0. **devops-preflight** — input: the target repo + the `<feature>` slug. Output:
   `docs/pipeline/<feature>/00-preflight.md` (CI platform, build/container tooling, registry,
   deploy trigger, observability stack, and — critically — the environment safety
   classification table). Run this FIRST. **If any environment relevant to this feature is
   `unknown`, surface that to the user before continuing** so they know live verification will
   be skipped there, not silently attempted.
1. **devops-specifier** — input: the feature request text. Output:
   `docs/pipeline/<feature>/01-spec.md`.
2. **devops-architect** — input: `01-spec.md` + `00-preflight.md`. Output:
   `02-architecture.md`, `adr/ADR-NNNN-*.md`, `02-open-questions.md`.
   - **STOP HERE if `02-open-questions.md` is non-empty.** Surface the open questions to the
     user verbatim and wait for answers (typical opens: which CI platform if none exists yet,
     release strategy choice, whether artifact signing is required, which observability
     backend, whether the deploy target crosses into platform-team's territory). Do NOT let
     the architect guess. Once the user answers, resume: re-run the architect with the answers
     so it finalizes `02-architecture.md` and the ADRs.
3. **devops-sme** — input: `02-architecture.md` (+ its ADRs) + `00-preflight.md`. Output:
   `03-tech-spec.md`.
4. **devops-implementer** — input: `03-tech-spec.md` **and** `00-preflight.md`. Output:
   CI/CD workflow files, Dockerfiles, release scripts, observability/alerting config +
   static checks (validation-first). No real workflow run, no publish, no comment pollution.
5. **devops-qa** — input: `01-spec.md`, `02-architecture.md`, `03-tech-spec.md`,
   `00-preflight.md`, and the produced artifacts. Output: `04-qa-report.md` (static
   validation, local sandbox dry-run, registry/publish plan, gated live sandbox verification)
   **and** structured records appended to `findings.yml`.
6. **devops-auditor** — input: the artifacts (+ spec/design for context). Output:
   `05-audit-report.md` (severity counts, cited findings) **and** structured records appended
   to `findings.yml`.

If `findings.yml` has open items after stages 5–6 (or any stage returned an escalation), run
the **Remediation loop** below before the final summary.

## Remediation loop (feedback routing)

Runs when `findings.yml` has open items after QA/Auditor, or whenever any agent returns an
escalation. The router decides *what* goes *where*; you dispatch. Follow the
`devops-team:devops-findings-protocol` contract.

1. **Triage.** Dispatch **devops-triage** — input: `findings.yml`. Output:
   `06-remediation-plan.md` (human-gate items, ordered auto-cascade, escalated items).
2. **Human gate.** Surface every "Needs a human decision" item to the user verbatim, with the
   proposed ADR, and STOP for their answer. This includes every item with `requires_deploy:
   true` — those are never auto-cascaded, full stop; the human reviews what would be published
   or deployed and does it themselves, outside this pipeline, if they choose to. Feed
   non-deploy answers to the proposed owner (usually the Architect) to finalize the ADR.
3. **Execute the auto-cascade in order (upstream-first).** For each work item, dispatch its
   proposed owner with ONLY the finding + the artifact it must touch. The owner ACCEPTS (does
   the work) or REASSIGNS up with a reason — if reassigned, re-run triage/dispatch for the new
   owner (max **3 up-hops** per finding, then escalate to the user).
4. **Cascade down.** An accepted upstream fix flows down: Architect → SME → Implementer (fix
   **+ non-regression static check**) → QA.
5. **Re-verify the changed surface only.** QA re-runs the affected static/dry-run checks
   (live sandbox verification only if the finding specifically requires it and the safety gate
   still allows it); the Auditor re-audits only touched artifacts. Do **not** re-run the whole
   validation suite or a full audit. Mark verified findings `closed` in `findings.yml`.
6. **Guardrails.** Stop and surface to the user when: a finding recurs after `verified`
   (convergence failure), the up-hop cap is hit, or the loop has run **3 iterations** without
   reaching zero open non-gated findings. Never loop silently.

The loop ends when `findings.yml` has no open non-gated findings (or the user accepts the
remainder). Nothing is ever committed, published, or deployed.

## Final summary

When the pipeline completes, print:

- The list of artifacts produced (full paths), including `00-preflight.md`, `findings.yml`,
  and (if the loop ran) `06-remediation-plan.md`.
- The environment classifications and which live-verification path QA took (or why it was
  skipped).
- The **QA verdict** (PASS/FAIL) and violation count.
- The **audit severity counts** (Critical/High/Medium/Low) and any blocking issues.
- The **remediation outcome**: findings opened / closed / escalated, and iterations run.
- Any pending real publish/deploy awaiting a human decision, called out explicitly.
- A one-line reminder that nothing was committed, published, or deployed, and the changes
  await the owner's review.
