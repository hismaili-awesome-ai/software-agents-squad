---
description: Preview or force the frontend-team routing decision (which pack — react, angular, or generic-web — would handle a given feature) without running the full pipeline. Useful in monorepos with more than one frontend target, or to sanity-check the workspace profile.
---

# /frontend-route

Run just Preflight (to refresh `docs/_workspace-profile.md` if needed) and the Router,
report the decision, and stop. Does not build anything.

**Task description (optional):** $ARGUMENTS
(If empty, report the workspace profile's detected target(s) and ask which feature/task to
route.)

## Steps

1. If `docs/_workspace-profile.md` doesn't exist or looks stale, dispatch
   **frontend-preflight** first — input: the target repo. It refreshes/creates the profile
   (and, if a feature slug is derivable from the arguments, also writes
   `docs/pipeline/<feature>/00-preflight.md`; otherwise it may skip the per-feature file and
   report the profile directly).
2. Dispatch **frontend-router** — input: `docs/_workspace-profile.md` (or the per-feature
   preflight file) and the task description. Output: `docs/pipeline/<feature>/00-router.md`,
   or, if no feature slug applies (a bare profile check), report the decision inline instead
   of forcing a pipeline folder into existence.
3. If the router reports open questions (ambiguous monorepo target, or a stack mismatch
   between the request and the repo), surface them verbatim — do not resolve them yourself.

## Rules
- **Read-only.** This command never dispatches Expert/Implementer/Auditor/QA/Auditor — it
  only reports the routing decision.
- **Never commit/stage.**

## Output
Report: the detected frontend target(s), the chosen pack (or the open question blocking a
choice), and the dispatch table (Expert/Implementer/Auditor agent names) that
`/frontend-feature` would use for this task.
