# Pod security
- **Apply the admission model this cluster actually uses.** Upstream Kubernetes enforces Pod
  Security Standards through namespace labels
  (`pod-security.kubernetes.io/enforce|audit|warn`); OpenShift enforces SCCs, and runs PSA
  alongside them. Reasoning about PSA labels in an SCC-governed repository — or the reverse —
  produces findings that are correct in the abstract and wrong here. Check the config's declared
  platform first.
- **Node agents are the exception, and they are not rare.** Log collectors, CNI plugins, node
  exporters, CSI drivers and OTel collectors in daemonset mode legitimately need `hostPath`,
  `hostNetwork`, `hostPID` or added capabilities. The finding is an *application workload* that
  has them, not an agent that needs them. Never flag these by pattern.
- **On OpenShift, a hardcoded `runAsUser` is usually the defect, not the fix.** The namespace's
  UID range is assigned at admission, and pinning a UID outside it makes the pod unschedulable
  under the restricted SCC. `runAsNonRoot: true` with no explicit UID is the portable form.
- **`allowPrivilegeEscalation: false`, a dropped `ALL` capability set and a read-only root
  filesystem** are the three that hold up under review. Flag a `privileged: true` container in
  a workload namespace as CRITICAL; flag the others by the repo's declared baseline.
- **A `securityContext` at pod level and at container level are not interchangeable** — the
  container's wins for the fields it sets. Read both before concluding a field is unset.
