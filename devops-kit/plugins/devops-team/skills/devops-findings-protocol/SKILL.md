---
name: devops-findings-protocol
description: Use whenever an agent RAISES a problem it cannot fix within its own authority (QA violation, audit finding, implementer/SME/architect ambiguity), ROUTES findings (the triage router), or ACCEPTS/REASSIGNS a routed item. Defines the structured finding schema, the layer→owner taxonomy, target-owned classification, the up-then-down routing discipline, the human-decision gate (including the mandatory gate on anything requiring a real publish or deploy), and the findings.yml lifecycle.
---

# Findings & routing protocol

The pipeline stays auditable because feedback is not prose passed in conversation — it is a
**structured record on disk** that a human can open, one decision per line. This skill is the
single source of truth for how findings are written, routed, and closed.

**Canonical ledger:** `docs/pipeline/<feature>/findings.yml`. Every raised item lives here.
**Human-readable routing output:** `docs/pipeline/<feature>/06-remediation-plan.md` (written
by `devops-triage`).

## The finding record

Append to `findings.yml` under a top-level `findings:` list. **The source fills only the
symptom half. The routing half is filled downstream — never by the source (a source agent does
not get to declare which layer owns the fix).**

```yaml
findings:
  - id: AUD-004                 # <SRC>-<seq>; SRC ∈ PRE|SPEC|ARCH|SME|IMPL|QA|AUD
    raised_by: devops-auditor
    stage: audit                # stage that raised it
    severity: Critical|High|Medium|Low
    symptom: "publish-image job grants packages:write to the whole workflow, not the job"
    evidence: ".github/workflows/release.yml:18"                                # path[:line]
    citation: "OWASP CI/CD Security Top 10 — CICD-SEC-6: Insufficient Credential Hygiene"
    suspected_layer: tech-spec      # HINT ONLY, non-binding: spec|architecture|tech-spec|impl|test
    proposes_decision: false        # true = the fix requires a human/architectural choice
    requires_deploy: false          # true = closing this finding would require publishing to a real registry or enabling a real deploy — ALWAYS human-gated regardless of proposes_decision
    # ---- routing half: filled downstream, never by the source ----
    status: open                    # see lifecycle below
    owner: null                     # devops-triage proposes; the TARGET confirms or reassigns
    owner_history: []                # [{by, action: accept|reassign, direction: up, reason, at}]
    target_artifacts: []             # the OWNER sets these when it accepts
    resolution: null                 # filled on close: what changed + the non-regression check ref
```

Rules for the source:
- State the **symptom**, not the cure. "publish job has a blanket `write-all` permission" —
  not "scope permissions to `packages: write` on that job."
- `evidence` is mandatory; if you cannot point to a job/step/file, do not raise it.
- `citation` is mandatory for `devops-architect` and `devops-auditor` findings (authority from
  the `devops-team:authoritative-references` allowlist).
- Set `suspected_layer` as a **hint**, `proposes_decision` honestly, and `requires_deploy:
  true` whenever closing the finding would need publishing an image/artifact to a real
  registry or enabling a real deploy — but do not set `owner`.

## Layer → owner taxonomy

| Layer | Owner | Owns artifacts |
|---|---|---|
| `spec` | devops-specifier | `01-spec.md` (FR/NFR, acceptance criteria) |
| `architecture` | devops-architect | `02-architecture.md`, `adr/*` |
| `tech-spec` | devops-sme | `03-tech-spec.md` |
| `impl` | devops-implementer | `.github/workflows/**`, `.gitlab-ci.yml`, `Dockerfile*`, release scripts, alert-rule configs (+ static checks) |
| `test` | devops-qa (gap) → devops-implementer (writes the check) | linting/dry-run checks |

## Target-owned classification (decision #3)

`devops-triage` proposes an owner from `suspected_layer` + the taxonomy. The proposed owner
then **either accepts or reassigns** — the receiving agent, not the source, decides whether the
item is really theirs:

- **Accept:** set `owner` to yourself, set `target_artifacts`, move `status: accepted`, do the
  work.
- **Reassign (up only):** append to `owner_history` `{by: <you>, action: reassign, direction:
  up, reason: "<why this is not my layer>"}`, set `owner` to the upstream layer's agent, leave
  `status: routed`. The orchestrator re-runs triage/dispatch for the new owner.

## Up-then-down routing discipline

Prevents ping-pong; guarantees termination.

```
DIAGNOSIS — up only:   impl → tech-spec → architecture → spec
  each hop is a target's accept/reassign decision. CAP: 3 up-hops, then escalate to human.
EXECUTION — down:      owner → SME (tech-spec) → Implementer (artifacts + NON-REGRESSION static check)
                             → QA (regression, changed surface) → Auditor (re-audit changed surface)
```

An item may move **up** during diagnosis or **down** during execution, never sideways and never
back up once execution starts. That makes each finding a DAG.

## The human-decision gate (decision #4)

If `proposes_decision: true` **or** `requires_deploy: true`, the item does **not**
auto-cascade. It surfaces to the user as an open question with a proposed ADR (e.g. "require
signed images cluster-wide vs per-critical-service," or "this fix requires publishing to the
production registry — review the publish plan and run it yourself"). Only after the user
decides — and, for `requires_deploy` items, only after the user runs the publish/deploy
themselves outside the pipeline — does the down-cascade (for the parts that don't need a real
publish/deploy) run. Mechanical findings (`proposes_decision: false`, `requires_deploy: false`
— an unpinned action tag, a missing lint check, a floating base-image tag) cascade without a
gate.

## findings.yml lifecycle

```
open ──(triage)──► routed ──(target accept)──► accepted ──► in-progress ──► fixed
  │                   │                                                        │
  │                   └─(target reassign up)─► routed (new owner)              ▼
  └─(proposes_decision or requires_deploy)─► escalated ─(user decides/publishes/deploys)─► routed
Convergence guard: a finding that recurs after `verified`, or exceeds the hop/iteration cap,
moves to `escalated` (human) — never silently looped again.
```

- `fixed` = artifact changed **and** a non-regression static check written for it.
- `verified` = QA re-ran the relevant checks (changed surface only) and the item's check
  passes with nothing else regressed.
- `closed` = `verified` **and** a targeted re-audit of the changed surface found nothing new.

## Escalations (any agent, mid-stage)

The same record is used when an agent is blocked by something outside its authority (an
ambiguous or wrong upstream artifact). Do **not** guess: append a finding with `raised_by:
<you>`, `suspected_layer` pointing up, and `symptom` describing the gap, then return control.
The orchestrator routes it like any other finding.

## Checklist
- [ ] Source filled symptom + evidence (+ citation for ARCH/AUD); did NOT set `owner`.
- [ ] `suspected_layer`, `proposes_decision`, and `requires_deploy` set honestly.
- [ ] Target accepted (owner + target_artifacts) or reassigned up with a reason.
- [ ] `proposes_decision` and `requires_deploy` items went through the human gate before any
      fix, publish, or deploy.
- [ ] Every closed item has a non-regression check and a changed-surface re-audit.
