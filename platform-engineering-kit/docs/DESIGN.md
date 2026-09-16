# Design rationale

Why this kit is shaped the way it is. The README says *what* it does; this says *why*, and
records the two safety rules that are not negotiable.

## The problem with one generalist chat

A single long conversation is expensive, context-hungry, and drifts. It also has no seam at
which anyone can disagree with it: the same reasoning that produced a design reviews it. A
pipeline of narrow roles has those seams by construction — the SME can tell the Architect the
design is under-specified, QA can fail what the Implementer built, and the Auditor can find the
whole thing unsafe regardless of whether it works.

Each role gets the cheapest model that does its job correctly (principle #1) and only the
artifacts it needs (principle #2).

## The safety boundary

Platform work can mutate shared, expensive, or hard-to-reverse infrastructure in a way an
application test suite never can. Two rules follow, and no agent definition may relax them.

### 1. No agent ever runs `terraform apply` or `terraform destroy`

IaC stages stop at `terraform plan`, which is read-only. Provisioning or destroying real cloud
infrastructure is a decision the human makes and executes themselves, outside this pipeline,
after reading the plan.

This is absolute rather than gated because the failure is unbounded and often unrecoverable: an
apply can create billable resources or destroy stateful ones, and no classification an agent can
compute tells it which. A gate that is *usually* right is worse than no automation here, because
it trains everyone to trust it.

The findings protocol carries this through the feedback loop too: a finding marked
`requires_apply: true` is human-gated regardless of anything else, so a remediation cascade can
never close a finding by provisioning something.

### 2. No agent applies or deletes against an `unknown` context

`00-preflight.md` classifies the current kube-context, and the classification is **asymmetric by
design**: a context is `local-ephemeral` only on an exact match against a known-local name
pattern (`kind-*`, `k3d-*`, `minikube`, `docker-desktop`, `crc*`). Everything else — including a
context that is unreadable, unset, or simply unfamiliar — is `unknown`, and `unknown` is unsafe.

The asymmetry is the point. The two possible errors are not equal:

| Error | Cost |
|---|---|
| A local cluster misclassified `unknown` | live verification is skipped; the report says so |
| A shared cluster misclassified `local-ephemeral` | someone's environment is mutated |

The first is an inconvenience recorded honestly as a coverage gap. The second is an incident.
So the pattern list may only ever grow by adding names that are unambiguously local — never by
loosening the default.

Where the current context is `unknown` and `kind`/`k3d` is available, QA stands up its own
throwaway cluster and destroys it afterwards. That is always preferred to relaxing the
classification.

## Static validation is a script

Everything deterministic belongs in a script, not in a model's judgement. The kit ships
`validators/render-gate.sh` and the per-technology validators it composes, so:

- the same change gets the same verdict twice
- a failure comes back as the tool's own error text, not a paraphrase
- **a check that could not run reports `SKIP`, never `PASS`** — a missing binary must not become
  a green build, and the gate names what it did not verify

That last rule is why `schema.sh` reads `kubeconform`'s per-resource verdict back rather than
trusting its exit code: `-ignore-missing-schemas` turns "I have no schema for this CRD" into
success, which would render the gate's most important blind spot as a green line.

## Judgement lives in lenses

What a schema cannot express lives in `audit-lenses/<technology>/`, loaded **only** for the
technologies a scope actually touches. A lens carries two things, and the second matters more:

1. the checks that need domain knowledge
2. **the reasons not to raise a finding**

An auditor that flags a DaemonSet log collector for missing node placement, or a Kustomize base
default that every overlay patches, is not being thorough — it is producing noise that trains
reviewers to skim. Every lens states its exceptions explicitly.

## What we carried forward from spring-boot-kit

This kit's v1 was built after auditing `spring-boot-kit`'s own `IMPROVEMENTS.md`, so the classes
of bug tracked there are addressed in the shipped definitions rather than pending as backlog:

- every agent whose body invokes a skill has `Skill` in its `tools:` list
- every agent that writes an artifact has `Write`
- skills are referenced by their plugin-scoped ids (`platform-team:<skill>`)
- the skills each role always needs are preloaded via `skills:` frontmatter rather than left to
  be discovered
- `install-local.sh` grants prefix-scoped permissions (`Bash(terraform:*)`) rather than
  exact-match strings that break on a flag variation
- a Stage 0 preflight exists, so no downstream agent probes the environment or assumes a CLI

## Self-improvement

Agents do not edit their own definitions — plugin agents do not hot-reload, and a role that can
rewrite its own mandate has no mandate. Proposed contract changes go to
[`../IMPROVEMENTS.md`](../IMPROVEMENTS.md); the maintainer reviews, applies, validates against
[`../TESTING.md`](../TESTING.md), and releases.
