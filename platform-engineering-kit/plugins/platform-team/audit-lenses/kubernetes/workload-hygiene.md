# Workload hygiene
- **Every container declares memory requests and limits.** An unbounded workload is evicted
  last and starves its neighbours first.
- **A missing CPU *limit* is not automatically a finding.** CPU limits throttle, and omitting
  them while setting requests is a deliberate, documented choice in many platform repos. Check
  the rules file and the tree: if the convention is requests-only, a manifest following it is
  correct, and the one that adds a limit is the outlier.
- **Placement of the value follows the repo's layering**, exactly as for node placement. A base
  with no limits that every overlay patches is the sanctioned pattern; the overlay that omits
  them is the finding.
- **Probes: check the kind before the field.** A `Job` or `CronJob` pod has no liveness or
  readiness probe by design — flagging one is a false positive. A long-running workload without
  a readiness probe cannot be rolled safely.
- **A liveness probe identical to the readiness probe is a hazard, not a convenience**: under
  load the two fire together, so a pod that is merely busy is killed rather than removed from
  the endpoints. Flag it where the repo's own probes differ elsewhere.
- **Slow starts belong in a `startupProbe`**, not in an inflated `initialDelaySeconds` on
  liveness — the latter delays real failure detection for the life of the pod.
- **Images are pinned to a tag at minimum, a digest where the repo says so. Never `:latest`.**
  An operand image chosen by an operator's CSV is not pinned in this repository at all — do not
  flag its absence from a manifest that never sets it.
- **`replicas: 1` is not a defect for a leader-elected controller or a singleton operand.**
  Compare against what the repo runs elsewhere before calling availability a finding.
