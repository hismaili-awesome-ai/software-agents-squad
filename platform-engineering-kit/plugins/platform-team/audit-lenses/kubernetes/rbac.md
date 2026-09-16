# RBAC and least privilege
- **Verify against what the workload actually calls**, not against a generic least-privilege
  ideal. A controller that reconciles its own CRs legitimately needs broad verbs on its own API
  group; the vendor's published bundle is the reference, and a permission that matches it is not
  a finding.
- **The escalation primitives outrank breadth.** `escalate`, `bind` and `impersonate`, and any
  binding to `cluster-admin`, matter more than a wide `get/list/watch`. A ServiceAccount that
  can grant itself permissions has no effective ceiling, whatever its Role says today.
- **`ClusterRoleBinding` where a `RoleBinding` would do is the common real defect** — it grants
  cluster-wide what the workload needs in one namespace. Check the subject's namespace against
  the scope of the role it is bound to.
- **Wildcards.** `*` on verbs, resources or apiGroups is a FAIL unless the repository documents
  why, or the vendor's own bundle requires it. Read that documentation before flagging.
- **An aggregated ClusterRole has empty `rules` by design** — its permissions come from
  `aggregationRule` and the labelled roles it collects. It is not a role with no permissions,
  and it is not a role that grants nothing.
- **Bindings outlive their subjects.** A binding referencing a ServiceAccount, group or user
  that no manifest in this repository creates is a finding: it either grants nothing, or grants
  something to a subject nobody here controls.
