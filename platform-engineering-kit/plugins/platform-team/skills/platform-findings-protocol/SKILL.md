---
name: platform-findings-protocol
description: Use whenever an agent RAISES a problem it cannot fix within its own authority (QA violation, audit finding, implementer/SME/architect ambiguity), ROUTES findings (the triage router), or ACCEPTS/REASSIGNS a routed item. Defines the structured finding schema, the layer→owner taxonomy, target-owned classification, the up-then-down routing discipline, the human-decision gate (including the mandatory gate on anything requiring terraform apply), and the findings.yml lifecycle.
---

# Findings & routing protocol

The pipeline stays auditable because feedback is not prose passed in conversation — it is a
**structured record on disk** that a human can open, one decision per line. This skill is the
single source of truth for how findings are written, routed, and closed.

**Canonical ledger:** `docs/pipeline/<feature>/findings.yml`. Every raised item lives here.
**Human-readable routing output:** `docs/pipeline/<feature>/06-remediation-plan.md` (written
by `platform-triage`).

## The finding record

Append to `findings.yml` under a top-level `findings:` list. **The source fills only the
symptom half. The routing half is filled downstream — never by the source (a source agent does
not get to declare which layer owns the fix).**

```yaml
findings:
  - id: AUD-004                 # <SRC>-<seq>; SRC ∈ PRE|SPEC|ARCH|SME|IMPL|QA|AUD
    raised_by: platform-auditor
    stage: audit                # stage that raised it
    severity: Critical|High|Medium|Low
    symptom: "Namespace payments-svc has no NetworkPolicy; all-pods-allow-all by default"
    evidence: "deploy/kustomize/overlays/prod/payments-svc/"                        # path or resource name
    citation: "CIS Kubernetes Benchmark 5.3.2 — Ensure that all Namespaces have NetworkPolicies defined"
    suspected_layer: tech-spec      # HINT ONLY, non-binding: spec|architecture|tech-spec|impl|test
    proposes_decision: false        # true = the fix requires a human/architectural choice
    requires_apply: false           # true = closing this finding would require `terraform apply` — ALWAYS human-gated regardless of proposes_decision
    # ---- routing half: filled downstream, never by the source ----
    status: open                    # see lifecycle below
    owner: null                     # platform-triage proposes; the TARGET confirms or reassigns
    owner_history: []               # [{by, action: accept|reassign, direction: up, reason, at}]
    target_artifacts: []            # the OWNER sets these when it accepts
    resolution: null                # filled on close: what changed + the non-regression check ref
```

Rules for the source:
- State the **symptom**, not the cure. "No NetworkPolicy in namespace X" — not "add a
  default-deny policy."
- `evidence` is mandatory; if you cannot point to a resource/path, do not raise it.
- `citation` is mandatory for `platform-architect` and `platform-auditor` findings (authority
  from the `platform-team:authoritative-references` allowlist).
- Set `suspected_layer` as a **hint**, `proposes_decision` honestly, and `requires_apply: true`
  whenever closing the finding would need `terraform apply`/`terraform destroy` — but do not
  set `owner`.

## Layer → owner taxonomy

| Layer | Owner | Owns artifacts |
|---|---|---|
| `spec` | platform-specifier | `01-spec.md` (FR/NFR, acceptance criteria) |
| `architecture` | platform-architect | `02-architecture.md`, `adr/*` |
| `tech-spec` | platform-sme | `03-tech-spec.md` |
| `impl` | platform-implementer | manifests/**, charts/**, terraform/**, gitops/** (+ policy/schema tests) |
| `test` | platform-qa (gap) → platform-implementer (writes the check) | policy/schema tests |

## Target-owned classification (decision #3)

`platform-triage` proposes an owner from `suspected_layer` + the taxonomy. The proposed owner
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
EXECUTION — down:      owner → SME (tech-spec) → Implementer (artifacts + NON-REGRESSION policy/schema check)
                             → QA (regression, changed surface) → Auditor (re-audit changed surface)
```

An item may move **up** during diagnosis or **down** during execution, never sideways and never
back up once execution starts. That makes each finding a DAG.

## The human-decision gate (decision #4)

If `proposes_decision: true` **or** `requires_apply: true`, the item does **not** auto-cascade.
It surfaces to the user as an open question with a proposed ADR (e.g. "adopt strict mTLS
cluster-wide vs per-namespace," or "this fix requires provisioning a new subnet via `terraform
apply` — review the plan and run it yourself"). Only after the user decides — and, for
`requires_apply` items, only after the user runs the apply themselves outside the pipeline —
does the down-cascade (for the parts that don't need an apply) run. Mechanical findings
(`proposes_decision: false`, `requires_apply: false` — missing NetworkPolicy, floating image
tag, missing resource limits) cascade without a gate.

## findings.yml lifecycle

```
open ──(triage)──► routed ──(target accept)──► accepted ──► in-progress ──► fixed
  │                   │                                                        │
  │                   └─(target reassign up)─► routed (new owner)              ▼
  └─(proposes_decision or requires_apply)─► escalated ─(user decides/applies)─► routed
Convergence guard: a finding that recurs after `verified`, or exceeds the hop/iteration cap,
moves to `escalated` (human) — never silently looped again.
```

- `fixed` = artifact changed **and** a non-regression policy/schema check written for it.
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
- [ ] `suspected_layer`, `proposes_decision`, and `requires_apply` set honestly.
- [ ] Target accepted (owner + target_artifacts) or reassigned up with a reason.
- [ ] `proposes_decision` and `requires_apply` items went through the human gate before any
      fix or apply.
- [ ] Every closed item has a non-regression check and a changed-surface re-audit.
