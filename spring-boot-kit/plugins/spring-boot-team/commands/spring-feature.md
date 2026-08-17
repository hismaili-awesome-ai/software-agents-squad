---
description: Orchestrate the full spring-boot-team pipeline (Specifier → Architect → SME → Implementer → QA → Auditor) to build a Java/Spring Boot feature, with a mandatory stop for architectural open questions and strict per-stage handoff artifacts.
---

# /spring-feature

Build the feature described below by running the **spring-boot-team** pipeline end to end, as the main session orchestrating six subagents. Do the coordination yourself; delegate each stage to its agent.

**Feature request:** $ARGUMENTS

## Non-negotiable rules (from CLAUDE.md)

- **Never `git add`/`commit`/`push`.** Leave everything in the working tree for the owner to review. (Hard rule #1.)
- **Minimal context per stage.** Pass each subagent ONLY its single input artifact (path), not the whole conversation or repo. (Principle #2.)
- **No comment pollution / no "AI-generated" comments** in code. (Hard rule #2/#3, principle #4.)
- **Authoritative sources only** for any claim; the Architect and Auditor cite official docs. (Principle #3/#8.)

## Setup

1. Derive a short kebab-case `<feature>` slug from the request.
2. Create the pipeline directory **in the target project**: `docs/pipeline/<feature>/` (and `docs/pipeline/<feature>/adr/`).
3. Announce the plan and the artifact paths before dispatching.

## Pipeline (run in order)

Dispatch each stage to its agent with only the stated input. After each stage, briefly report the artifact path produced before moving on.

0. **spring-preflight** — input: the target repo + the `<feature>` slug. Output: `docs/pipeline/<feature>/00-preflight.md` (build tool, build root/module, test commands, container engine, Testcontainers env). Run this FIRST. If it reports a blocking issue (e.g. no container engine is up), surface it to the user before continuing — integration tests will fail otherwise. Downstream build/test stages MUST use the `## Commands` block from this artifact; never hardcode `./mvnw` or assume Docker.
1. **spring-specifier** — input: the feature request text. Output: `docs/pipeline/<feature>/01-spec.md`.
2. **spring-architect** — input: `01-spec.md`. Output: `02-architecture.md`, `adr/ADR-NNNN-*.md`, `02-open-questions.md`.
   - **STOP HERE if `02-open-questions.md` is non-empty.** Surface the open questions to the user verbatim and wait for answers. Do NOT let the architect guess. Once the user answers, resume: re-run the architect with the answers so it finalizes `02-architecture.md` and the ADRs. Only continue past this point when open questions are resolved.
3. **spring-sme** — input: `02-architecture.md` (+ its ADRs). Output: `03-tech-spec.md`.
4. **spring-implementer** — input: `03-tech-spec.md` **and** `00-preflight.md`. Output: tests + code under `src/` (TDD: tests first, then code; the preflight `verify` command green). No comment pollution.
5. **spring-qa** — input: `01-spec.md`, `02-architecture.md`, `03-tech-spec.md`, `00-preflight.md`, and `src/`. Output: `04-qa-report.md` (PASS/FAIL) **and** structured records appended to `findings.yml`.
6. **spring-auditor** — input: `src/` (+ spec/design for context). Output: `05-audit-report.md` (severity counts) **and** structured records appended to `findings.yml`.

If `findings.yml` has open items after stages 5–6 (or any stage returned an escalation), run the **Remediation loop** below before the final summary.

## Remediation loop (feedback routing)

Runs when `findings.yml` has open items after QA/Auditor, or whenever any agent returns an escalation. The router decides *what* goes *where*; you dispatch. Follow the `spring-boot-team:spring-findings-protocol` contract.

1. **Triage.** Dispatch **spring-triage** — input: `findings.yml`. Output: `06-remediation-plan.md` (human-gate items, ordered auto-cascade, escalated items).
2. **Human gate.** Surface every "Needs a human decision" item to the user verbatim, with the proposed ADR, and STOP for their answer. Never let an agent auto-adopt an architectural/security decision (e.g. OIDC). Feed answers to the proposed owner (usually the Architect) to finalize the ADR.
3. **Execute the auto-cascade in order (upstream-first).** For each work item, dispatch its proposed owner with ONLY the finding + the artifact it must touch. The owner ACCEPTS (does the work) or REASSIGNS up with a reason — if reassigned, re-run triage/dispatch for the new owner (max **3 up-hops** per finding, then escalate to the user).
4. **Cascade down.** An accepted upstream fix flows down: Architect → SME → Implementer (fix **+ non-regression test**) → QA.
5. **Re-verify the changed surface only.** QA re-runs the affected tests (preflight `verify`, scoped to the change); the Auditor re-audits only touched files. Do **not** re-run the whole suite or a full audit. Mark verified findings `closed` in `findings.yml`.
6. **Guardrails.** Stop and surface to the user when: a finding recurs after `verified` (convergence failure), the up-hop cap is hit, or the loop has run **3 iterations** without reaching zero open non-gated findings. Never loop silently.

The loop ends when `findings.yml` has no open non-gated findings (or the user accepts the remainder). Nothing is ever committed.

## Final summary

When the pipeline completes, print:

- The list of artifacts produced (full paths), including `00-preflight.md`, `findings.yml`, and (if the loop ran) `06-remediation-plan.md`.
- The **QA verdict** (PASS/FAIL) and violation count.
- The **audit severity counts** (Critical/High/Medium/Low) and any blocking issues.
- The **remediation outcome**: findings opened / closed / escalated, and iterations run.
- A one-line reminder that nothing was committed and the changes await the owner's review.
