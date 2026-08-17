---
description: Orchestrate the full frontend-team pipeline (Specifier → Designer → Architect → SME → Implementer → QA → Auditor) to build a frontend UI feature, with mandatory stops for design and architectural open questions and strict per-stage handoff artifacts.
---

# /frontend-feature

Build the feature described below by running the **frontend-team** pipeline end to end, as
the main session orchestrating the shared stages plus the stack pack the Router selects. Do
the coordination yourself; delegate each stage to its agent.

**Feature request:** $ARGUMENTS

## Non-negotiable rules (from CLAUDE.md)

- **Never `git add`/`commit`/`push`.** Leave everything in the working tree for the owner to
  review. (Hard rule #1.)
- **Minimal context per stage.** Pass each subagent ONLY its stated input artifact(s), not
  the whole conversation or repo. (Principle #2.)
- **No comment pollution / no "AI-generated" comments** in code. (Hard rule #2/#3,
  principle #4.)
- **Authoritative sources only** for any claim; the Designer, Architect, and Auditor cite
  official docs. (Principle #3/#8.)

## Setup

1. Derive a short kebab-case `<feature>` slug from the request.
2. Create the pipeline directory **in the target project**:
   `docs/pipeline/<feature>/` (and `docs/pipeline/<feature>/adr/`).
3. Announce the plan and the artifact paths before dispatching.

## Pipeline (run in order)

Dispatch each stage to its agent with only the stated input. After each stage, briefly
report the artifact path produced before moving on.

0. **frontend-preflight** — input: the target repo + the `<feature>` slug. Output:
   `docs/_workspace-profile.md` (created/refreshed — the durable, cross-feature cache) and
   `docs/pipeline/<feature>/00-preflight.md` (package manager, framework, styling system,
   test runner, existing design-system facts, dev/build/test/lint commands). Run this
   FIRST. If it reports a blocking issue, surface it before continuing. Downstream stages
   MUST use the `## Commands` block from this artifact; never hardcode a package manager or
   script name.
0b. **frontend-router** — input: `docs/_workspace-profile.md` and the feature request text.
   Output: `docs/pipeline/<feature>/00-router.md` — which pack (`react` | `angular` |
   `generic-web` fallback) supplies the Expert/Implementer/Auditor agents for stages 4, 5,
   and 7 below.
   - **STOP HERE if `00-router.md` has open questions** (ambiguous monorepo target, or the
     request names a stack the repo doesn't have). Surface verbatim and wait for the user to
     pick a target/stack before continuing.
   - From here on, "the Expert", "the Implementer", and "the Auditor" mean the three agents
     named in `00-router.md`'s Decision table — dispatch those specific agent names, not a
     hardcoded default.
1. **frontend-specifier** — input: the feature request text. Output:
   `docs/pipeline/<feature>/01-spec.md`.
2. **frontend-designer** — input: `01-spec.md`. Output: `02-design.md`,
   `02-open-questions.md`.
   - **STOP HERE if `02-open-questions.md` is non-empty.** Surface it to the user verbatim
     and wait for answers. Once answered, resume: re-run the designer with the answers.
3. **frontend-architect** — input: `01-spec.md`, `02-design.md`. Output:
   `03-architecture.md`, `adr/ADR-NNNN-*.md`, `03-open-questions.md`.
   - **STOP HERE if `03-open-questions.md` is non-empty.** Same protocol as above — surface
     verbatim, wait, resume, let the architect finalize `03-architecture.md` and the ADRs.
4. **The Expert** (per `00-router.md` — e.g. `react-expert`, `angular-expert`, or the
   generic-web fallback `frontend-sme`) — input: `03-architecture.md` (+ ADRs),
   `02-design.md`. Output: `04-tech-spec.md`.
5. **The Implementer** (per `00-router.md` — e.g. `react-implementer`,
   `angular-implementer`, or the fallback `frontend-implementer`) — input:
   `04-tech-spec.md` **and** `00-preflight.md`. Output: code + tests (test-first for
   logic/hooks; the preflight `build`/`lint`/`typecheck` commands clean). No comment
   pollution.
6. **frontend-qa** — input: `01-spec.md`, `02-design.md`, `03-architecture.md`,
   `04-tech-spec.md`, `00-preflight.md`, and the implemented code. Output: `05-qa-report.md`
   (PASS/FAIL, with rendered screenshots + an a11y scan) **and** structured records
   appended to `findings.yml`.
7. **The Auditor** (per `00-router.md` — e.g. `react-auditor`, `angular-auditor`, or the
   fallback `frontend-auditor`) — input: the implemented code (+ spec/design for context).
   Output: `06-audit-report.md` (severity counts) **and** structured records appended to
   `findings.yml`.

If `findings.yml` has open items after stages 6–7 (or any stage returned an escalation), run
the **Remediation loop** below before the final summary.

## Remediation loop (feedback routing)

Runs when `findings.yml` has open items after QA/Auditor, or whenever any agent returns an
escalation. The router decides *what* goes *where*; you dispatch. Follow the
`frontend-team:frontend-findings-protocol` contract.

1. **Triage.** Dispatch **frontend-triage** — input: `findings.yml`. Output:
   `07-remediation-plan.md` (human-gate items, ordered auto-cascade, escalated items).
2. **Human gate.** Surface every "Needs a human decision" item to the user verbatim, with
   the proposed ADR, and STOP for their answer. Never let an agent auto-adopt a design or
   architectural decision. Feed answers to the proposed owner to finalize.
3. **Execute the auto-cascade in order (upstream-first).** For each work item, dispatch its
   proposed owner with ONLY the finding + the artifact it must touch. The owner ACCEPTS
   (does the work) or REASSIGNS with a reason — if reassigned, re-run triage/dispatch for
   the new owner (max **4 up-hops** per finding, then escalate to the user).
4. **Cascade down.** An accepted upstream fix flows down: Designer/Architect → the pack's
   Expert → the pack's Implementer (fix **+ non-regression test**) → QA.
5. **Re-verify the changed surface only.** QA re-runs the affected tests and re-screenshots
   only the changed views; the Auditor re-audits only touched files. Do **not** re-run the
   whole suite or a full audit. Mark verified findings `closed` in `findings.yml`.
6. **Guardrails.** Stop and surface to the user when: a finding recurs after `verified`
   (convergence failure), the up-hop cap is hit, or the loop has run **3 iterations**
   without reaching zero open non-gated findings. Never loop silently.

The loop ends when `findings.yml` has no open non-gated findings (or the user accepts the
remainder). Nothing is ever committed.

## Final human-facing check

Once the pipeline (and any remediation loop) completes, do one more thing yourself, as the
orchestrating session — not a subagent: start the dev server and actually look at the
feature in a browser (use the `run`/`browse` skill if available) before declaring the task
done. `frontend-qa`'s automated Playwright pass is necessary but a live look by the
orchestrating session is the standing bar for "this actually works," same as any other
frontend change.

## Final summary

When the pipeline completes, print:

- The list of artifacts produced (full paths), including `docs/_workspace-profile.md`,
  `00-preflight.md`, `00-router.md` (and the pack it selected), `findings.yml`, and (if the
  loop ran) `07-remediation-plan.md`.
- The **QA verdict** (PASS/FAIL) and violation count.
- The **audit severity counts** (Critical/High/Medium/Low) and any blocking issues.
- The **remediation outcome**: findings opened / closed / escalated, and iterations run.
- A one-line reminder that nothing was committed and the changes await the owner's review.
