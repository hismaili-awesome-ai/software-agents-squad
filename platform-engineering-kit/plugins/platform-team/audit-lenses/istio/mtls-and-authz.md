# Mesh security policy
- **An `AuthorizationPolicy` with an empty `spec: {}` denies everything in its scope.** It reads
  like a no-op and behaves like a default-deny. Before flagging one as ineffective, confirm
  which it is — and before flagging a namespace as having no deny posture, check whether this is
  it.
- **`ALLOW` policies never deny.** Absence of any policy is allow-all; adding an ALLOW rule to a
  namespace with no DENY or default-deny narrows nothing. The finding is the missing baseline,
  not the ALLOW rule.
- **`PeerAuthentication` mode is layered**: mesh-wide, then namespace, then workload selector,
  most specific winning. A `PERMISSIVE` namespace under a `STRICT` mesh is a real hole; a
  `PERMISSIVE` posture the repo documents as a migration step, with an end state recorded, is
  not — say which one you found.
- **Injection labels are version-specific.** `istio-injection: enabled` does nothing on a
  revisioned control plane, which reads `istio.io/rev`. A namespace carrying the wrong one has
  no sidecars at all, and every mesh policy scoped to it is inert — check this before auditing
  any policy that depends on the sidecar.
- **A `DestinationRule` with `ISTIO_MUTUAL` against a workload outside the mesh fails closed.**
  Where the repo documents a namespace or external service as mesh-excluded, its plaintext
  traffic is the design, not a gap.
