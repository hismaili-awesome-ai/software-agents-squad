# The pipeline contract

Every handoff in this kit is a **file on disk**, not a message in a conversation. That is what
makes the pipeline auditable: you can open any stage's output and see what it was given, what it
produced, and what it decided — without re-running anything.

Artifacts land in the **target project**, under `docs/pipeline/<feature>/`.

## Stages

| # | Agent | Reads | Writes |
|---|---|---|---|
| 0 | `platform-preflight` | the target repo, the live kube-context | `00-preflight.md` |
| 1 | `platform-specifier` | the raw request | `01-spec.md` |
| 2 | `platform-architect` | `01-spec.md`, `00-preflight.md` | `02-architecture.md`, `adr/ADR-NNNN-*.md`, `02-open-questions.md` |
| 3 | `platform-sme` | `02-architecture.md` + its ADRs, `00-preflight.md` | `03-tech-spec.md` |
| 4 | `platform-implementer` | `03-tech-spec.md`, `00-preflight.md` | the artifacts, + implementation notes appended to `03-tech-spec.md` |
| 5 | `platform-qa` | `01`–`03`, `00-preflight.md`, the artifacts | `04-qa-report.md`, records in `findings.yml` |
| 6 | `platform-auditor` | the artifacts (+ spec/design for context) | `05-audit-report.md`, records in `findings.yml` |
| — | `platform-triage` | `findings.yml` | `06-remediation-plan.md` |

Each subagent is given **only the artifacts in its Reads column** — a path, not a restated copy,
and never the whole conversation or the whole repo. That is principle #2 of the workspace
charter, and it is the reason this kit is affordable to run.

## Two stop conditions the orchestrator must honour

1. **`02-open-questions.md` is non-empty** → surface it verbatim and wait. The architect does not
   guess a cloud provider, a tenancy model or an mTLS posture.
2. **`00-preflight.md` classifies the context `unknown`** → say so before continuing, so the user
   knows live verification will be skipped or routed to a throwaway cluster rather than silently
   attempted against their real context.

## findings.yml

The ledger every stage appends to and `platform-triage` routes. Its schema, the layer→owner
taxonomy, the up-then-down routing discipline, the human-decision gate and the lifecycle are
defined in one place — the `platform-team:platform-findings-protocol` skill — and that skill, not
this file, is authoritative. This document only records where the ledger lives and who writes it.

Sources fill the symptom half (`symptom`, `evidence`, `citation`, `severity`, `suspected_layer`,
`proposes_decision`, `requires_apply`) and never set `owner`. Triage proposes an owner; the
target accepts or reassigns up.

## The render gate

Static validation is a **script**, not a judgement call:
`${CLAUDE_PLUGIN_ROOT}/validators/render-gate.sh`. The Implementer runs it before reporting, QA
runs it as Tier 1, and the Auditor runs it once before reading anything. It prints one
PASS/FAIL/SKIP line per target, so nothing downstream has to re-render a target by hand or read
rendered YAML it did not need.

A green gate means everything **builds**. It asserts nothing about whether the design is right —
that is what the audit lenses and the Auditor are for.

## What never happens, at any stage

- No `git add`, `commit`, or `push`. Changes are left in the working tree for the owner.
- No `terraform apply` or `terraform destroy`. Ever, by any agent. See [DESIGN.md](./DESIGN.md).
- No apply or delete against a context classified `unknown`.
