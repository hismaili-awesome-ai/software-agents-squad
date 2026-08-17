---
name: frontend-findings-protocol
description: Use whenever an agent RAISES a problem it cannot fix within its own authority (QA violation, audit finding, expert/implementer/architect/designer ambiguity), ROUTES findings (frontend-triage), or ACCEPTS/REASSIGNS a routed item. Defines the structured finding schema, the layer-to-owner taxonomy (including the router-selected pack), target-owned classification, the up-then-down routing discipline, the human-decision gate, and the findings.yml lifecycle.
---

# Findings & routing protocol

The pipeline stays auditable because feedback is not prose passed in conversation — it is a
**structured record on disk** that a human can open, one decision per line. This skill is
the single source of truth for how findings are written, routed, and closed.

**Canonical ledger:** `docs/pipeline/<feature>/findings.yml`. Every raised item lives here.
**Human-readable routing output:** `docs/pipeline/<feature>/07-remediation-plan.md` (written
by `frontend-triage`).

## The finding record

Append to `findings.yml` under a top-level `findings:` list. **The source fills only the
symptom half. The routing half is filled downstream — never by the source.**

```yaml
findings:
  - id: AUD-004                 # <SRC>-<seq>; SRC ∈ PRE|RTE|SPEC|DES|ARCH|SME|IMPL|QA|AUD
    raised_by: react-auditor
    stage: audit                # stage that raised it
    severity: Critical|High|Medium|Low
    symptom: "Icon-only button has no accessible name"        # observable, factual
    evidence: "IconButton.tsx:18"                              # file:line or screenshot/test ref
    citation: "WCAG 2.2 SC 4.1.2 Name, Role, Value"             # required for ARCH/DES/AUD
    suspected_layer: impl           # HINT ONLY, non-binding: spec|design|architecture|tech-spec|impl|test
    proposes_decision: false        # true = the fix requires a human/design/architectural choice
    # ---- routing half: filled downstream, never by the source ----
    status: open                    # see lifecycle below
    owner: null                     # frontend-triage proposes; the TARGET confirms or reassigns
    owner_history: []               # [{by, action: accept|reassign, direction: up, reason, at}]
    target_artifacts: []            # the OWNER sets these when it accepts
    resolution: null                # filled on close: what changed + the non-regression test ref
```

Rules for the source:
- State the **symptom**, not the cure. "Icon-only button has no accessible name" — not "add
  `aria-label`."
- `evidence` is mandatory; if you cannot cite `file:line`, a screenshot filename, or a test
  name, do not raise it.
- `citation` is mandatory for `frontend-designer`/`frontend-architect` and any Auditor
  finding (authority from `frontend-team:authoritative-references`).
- Set `suspected_layer` as a **hint** and `proposes_decision` honestly — but do not set
  `owner`.

## Layer → owner taxonomy

| Layer | Owner | Owns artifacts |
|---|---|---|
| `spec` | `frontend-specifier` | `01-spec.md` |
| `design` | `frontend-designer` | `02-design.md` |
| `architecture` | `frontend-architect` | `03-architecture.md`, `adr/*` |
| `tech-spec` | **the pack's Expert** (per `00-router.md` — `react-expert`, `angular-expert`, or the generic-web fallback `frontend-sme`) | `04-tech-spec.md` |
| `impl` | **the pack's Implementer** (per `00-router.md`) | `src/**` (+ its tests) |
| `test` | `frontend-qa` (gap) → the pack's Implementer (writes the test) | `src/test/**` |

Because the tech-spec/impl/test layers resolve to a **pack-specific agent name**, `frontend-triage`
reads `00-router.md` before proposing an owner for a finding whose `suspected_layer` is
`tech-spec` or `impl` — it never hardcodes `frontend-sme`/`frontend-implementer` when a
dedicated pack is in play.

## Target-owned classification (decision #3)

`frontend-triage` proposes an owner from `suspected_layer` + the taxonomy (resolved through
`00-router.md` for pack-specific layers). The proposed owner then **either accepts or
reassigns**:

- **Accept:** set `owner` to yourself, set `target_artifacts`, move `status: accepted`, do
  the work.
- **Reassign (up only):** append to `owner_history` `{by: <you>, action: reassign,
  direction: up, reason: "<why this is not my layer>"}`, set `owner` to the upstream layer's
  agent, leave `status: routed`. The orchestrator re-runs triage/dispatch for the new owner.

## Up-then-down routing discipline

Prevents ping-pong; guarantees termination.

```
DIAGNOSIS — up only:   impl → tech-spec → architecture → design → spec
  each hop is a target's accept/reassign decision. CAP: 4 up-hops, then escalate to human.
EXECUTION — down:      owner → (Designer/Architect →) the pack's Expert (tech-spec)
                             → the pack's Implementer (code + NON-REGRESSION test)
                             → QA (regression, changed surface)
                             → the pack's Auditor (re-audit changed surface)
```

An item may move **up** during diagnosis or **down** during execution, never sideways and
never back up once execution starts. That makes each finding a DAG.

## The human-decision gate (decision #4)

If `proposes_decision: true`, the item does **not** auto-cascade. It surfaces to the user as
an open question with a proposed ADR (e.g. "introduce a semantic 'danger' color token vs.
reuse the accent color"). Only after the user decides does the down-cascade run. Mechanical
findings (`proposes_decision: false` — a missing accessible name, an unstable `key` prop, an
unsanitized `innerHTML`) cascade without a gate.

## findings.yml lifecycle

```
open ──(triage)──► routed ──(target accept)──► accepted ──► in-progress ──► fixed
  │                   │                                                        │
  │                   └─(target reassign up)─► routed (new owner)              ▼
  └─(proposes_decision)─► escalated ─(user decides)─► routed        verified ─► closed
Convergence guard: a finding that recurs after `verified`, or exceeds the hop/iteration cap,
moves to `escalated` (human) — never silently looped again.
```

- `fixed` = code changed **and** a non-regression test written for it.
- `verified` = QA re-ran the relevant tests/screenshots (changed surface only) and the
  item's check passes with nothing else regressed.
- `closed` = `verified` **and** a targeted re-audit of the changed surface found nothing new.

## Escalations (any agent, mid-stage)

The same record is used when an agent is blocked by something outside its authority (an
ambiguous or wrong upstream artifact, or — for `frontend-router` — a routing decision it
cannot make alone). Do **not** guess: append a finding with `raised_by: <you>`,
`suspected_layer` pointing up, and `symptom` describing the gap, then return control. The
orchestrator routes it like any other finding.

## Checklist
- [ ] Source filled symptom + evidence (+ citation for DES/ARCH/AUD); did NOT set `owner`.
- [ ] `suspected_layer` and `proposes_decision` set honestly.
- [ ] Triage resolved pack-specific layers (`tech-spec`, `impl`) through `00-router.md`, not
      a hardcoded agent name.
- [ ] Target accepted (owner + target_artifacts) or reassigned up with a reason.
- [ ] `proposes_decision` items went through the human gate before any fix.
- [ ] Every closed item has a non-regression test and a changed-surface re-audit.
