---
name: incident-response-conventions
description: Use when designing or specifying incident severity taxonomy, on-call escalation, runbooks, or blameless postmortem process. Grounded in the Google SRE Book's incident-management and postmortem culture material. Produces process/documentation artifacts, not code.
---

# Incident response conventions

Process idioms grounded in the Google SRE Book's incident-management chapters (see
`devops-team:authoritative-references`). This is one of the few areas of this kit whose
deliverable is documentation and process definition rather than pipeline code — treat a
runbook or a severity policy with the same rigor as a workflow file, not as an afterthought.

## Severity taxonomy

Define a small, fixed set of severities the whole team uses consistently — ambiguity here is
what causes miscalibrated paging:

| Severity | Definition | Response |
|---|---|---|
| SEV-1 | Full outage or major user-visible impact, no workaround | Page immediately; incident commander assigned; all-hands if needed |
| SEV-2 | Partial degradation or impact to a subset of users/functionality | Page on-call; incident commander if not resolved quickly |
| SEV-3 | Minor impact or a near-miss that didn't reach users | Ticket-routed; investigated during business hours |

Adjust the exact number of tiers and their definitions to the spec's stated NFRs — the point is
that the taxonomy is written down and stable, not that it matches this table exactly.

## On-call escalation

- State the primary/secondary escalation path and the timeout before escalating (e.g. "page
  primary; if unacknowledged in 5 minutes, page secondary").
- An alert's severity determines its escalation path — a SEV-1 alert's escalation policy is not
  the same as a SEV-3's; do not route everything through one generic policy.

## Runbooks

Every alert that pages (per `devops-team:observability-conventions`) needs a runbook the
responder can follow under pressure. A runbook states, at minimum:

1. **What this alert means** — the symptom and the SLI it's tied to.
2. **First checks** — the two or three fastest things to look at to confirm/scope impact.
3. **Likely causes** — ranked by frequency, each with its own quick diagnostic step.
4. **Mitigation** — the fastest safe action to reduce user impact (which may be "roll back
   the last deploy" — point at the rollback trigger from `devops-team:release-strategies`
   rather than re-deriving it here).
5. **Escalation** — who/what to page if the first checks don't resolve or scope it.

A runbook that only restates the alert's condition without an actionable next step is not
done.

## Blameless postmortems

- Every SEV-1 (and any SEV-2 the team decides warrants it) gets a written postmortem: timeline,
  impact, root cause(s) (plural — most incidents have more than one contributing factor),
  what went well, what went poorly, and concrete action items with owners.
- **Blameless** means the postmortem examines the system and process that allowed the incident,
  not who made the mistake — a postmortem that names an individual as "the cause" has failed
  its purpose regardless of factual accuracy, because it discourages the honest reporting the
  next incident needs.
- Action items get tracked to completion, not just written down — an untracked action item is
  a postmortem that produced no actual improvement.

## Checklist
- [ ] Severity taxonomy is a small, fixed, written table — not decided ad hoc per incident.
- [ ] Escalation policy is defined per severity, with an explicit timeout before escalating.
- [ ] Every paging alert has a runbook covering symptom, first checks, likely causes,
      mitigation, and escalation.
- [ ] Postmortems are blameless in framing and produce tracked action items, not just a
      narrative.
