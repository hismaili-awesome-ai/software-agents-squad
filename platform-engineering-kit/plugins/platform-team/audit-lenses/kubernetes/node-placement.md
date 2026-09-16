# Node placement
- Verify selector and toleration **against the values used elsewhere in the repo** — a
  plausible-looking but non-existent label is a FAIL. Flagging one without the other is itself a
  failure.
- **Placement belongs at the layer the repo's convention puts it.** If the repo places it in
  per-environment overlays or per-cluster values, a base manifest carrying none is **correct** —
  do not flag it. The overlay that omits it is the finding.
- **Verify the field path per kind**, since it differs: a Subscription's operator pod config, a
  controller CR's own placement stanza, a multi-component CR that requires the block on *every*
  component (no global field), a plain Deployment/Job's pod template.
- **DaemonSet exception.** Collectors and agents that must run on every node (log collectors,
  node exporters, OTel collectors in daemonset mode) are intentionally **not** pinned. Never
  flag these as missing placement.
