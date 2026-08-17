---
name: spring-findings-protocol
description: Use whenever an agent RAISES a problem it cannot fix within its own authority (QA violation, audit finding, implementer/SME/architect ambiguity), ROUTES findings (the triage router), or ACCEPTS/REASSIGNS a routed item. Defines the structured finding schema, the layer→owner taxonomy, target-owned classification, the up-then-down routing discipline, the human-decision gate, and the findings.yml lifecycle.
---

# Findings & routing protocol

The pipeline stays auditable because feedback is not prose passed in conversation — it is a
**structured record on disk** that a human can open, one decision per line. This skill is the
single source of truth for how findings are written, routed, and closed.

**Canonical ledger:** `docs/pipeline/<feature>/findings.yml`. Every raised item lives here.
**Human-readable routing output:** `docs/pipeline/<feature>/06-remediation-plan.md` (written by `spring-triage`).

## The finding record

Append to `findings.yml` under a top-level `findings:` list. **The source fills only the
symptom half. The routing half is filled downstream — never by the source (a source agent
does not get to declare which layer owns the fix).**

```yaml
findings:
  - id: AUD-003                 # <SRC>-<seq>; SRC ∈ PRE|SPEC|ARCH|SME|IMPL|QA|AUD
    raised_by: spring-auditor
    stage: audit                # stage that raised it
    severity: Critical|High|Medium|Low
    symptom: "Endpoint X uses HTTP Basic; no bearer-token validation"   # observable, factual
    evidence: "SecurityConfig.java:42"                                   # file:line or test name
    citation: "OWASP ASVS V2; Spring Security OAuth2 Resource Server ref"  # required for ARCH/AUD
    suspected_layer: architecture   # HINT ONLY, non-binding: spec|architecture|tech-spec|impl|test
    proposes_decision: true         # true = the fix requires a human/architectural choice
    # ---- routing half: filled downstream, never by the source ----
    status: open                    # see lifecycle below
    owner: null                     # spring-triage proposes; the TARGET confirms or reassigns
    owner_history: []               # [{by, action: accept|reassign, direction: up, reason, at}]
    target_artifacts: []            # the OWNER sets these when it accepts
    resolution: null                # filled on close: what changed + the non-regression test ref
```

Rules for the source:
- State the **symptom**, not the cure. "N+1 on `ordersFor`" — not "add `@EntityGraph`".
- `evidence` is mandatory; if you cannot cite `file:line` or a test, do not raise it.
- `citation` is mandatory for `spring-architect` and `spring-auditor` findings (authority from
  the `spring-boot-team:authoritative-references` allowlist).
- Set `suspected_layer` as a **hint** and `proposes_decision` honestly — but do not set `owner`.

## Layer → owner taxonomy

| Layer | Owner | Owns artifacts |
|---|---|---|
| `spec` | spring-specifier | `01-spec.md` (FR/NFR, acceptance criteria) |
| `architecture` | spring-architect | `02-architecture.md`, `adr/*` |
| `tech-spec` | spring-sme | `03-tech-spec.md` |
| `impl` | spring-implementer | `src/**` (+ its tests) |
| `test` | spring-qa (gap) → spring-implementer (writes test) | `src/test/**` |

## Target-owned classification (decision #3)

`spring-triage` proposes an owner from `suspected_layer` + the taxonomy. The proposed owner
then **either accepts or reassigns** — the receiving agent, not the source, decides whether the
item is really theirs:

- **Accept:** set `owner` to yourself, set `target_artifacts`, move `status: accepted`, do the work.
- **Reassign (up only):** append to `owner_history` `{by: <you>, action: reassign, direction: up,
  reason: "<why this is not my layer>"}`, set `owner` to the upstream layer's agent, leave
  `status: routed`. The orchestrator re-runs triage/dispatch for the new owner.

## Up-then-down routing discipline

Prevents ping-pong; guarantees termination.

```
DIAGNOSIS — up only:   impl → tech-spec → architecture → spec
  each hop is a target's accept/reassign decision. CAP: 3 up-hops, then escalate to human.
EXECUTION — down:      owner → SME (tech-spec) → Implementer (code + NON-REGRESSION test)
                             → QA (regression, changed surface) → Auditor (re-audit changed surface)
```

An item may move **up** during diagnosis or **down** during execution, never sideways and never
back up once execution starts. That makes each finding a DAG.

## The human-decision gate (decision #4)

If `proposes_decision: true`, the item does **not** auto-cascade. It surfaces to the user as an
open question with a proposed ADR (e.g. "adopt OIDC vs. session vs. custom JWT"). Only after the
user decides does the down-cascade run. Mechanical findings (`proposes_decision: false` — N+1,
missing `@Transactional`, plaintext password) cascade without a gate.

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
- `verified` = QA re-ran the relevant tests (changed surface only) and the item's test passes
  with nothing else regressed.
- `closed` = `verified` **and** a targeted re-audit of the changed surface found nothing new.

## Escalations (any agent, mid-stage)

The same record is used when an agent is blocked by something outside its authority (an
ambiguous or wrong upstream artifact). Do **not** guess: append a finding with `raised_by: <you>`,
`suspected_layer` pointing up, and `symptom` describing the gap, then return control. The
orchestrator routes it like any other finding.

## Checklist
- [ ] Source filled symptom + evidence (+ citation for ARCH/AUD); did NOT set `owner`.
- [ ] `suspected_layer` and `proposes_decision` set honestly.
- [ ] Target accepted (owner + target_artifacts) or reassigned up with a reason.
- [ ] `proposes_decision` items went through the human gate before any fix.
- [ ] Every closed item has a non-regression test and a changed-surface re-audit.
