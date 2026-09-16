# AppProject tenancy and RBAC
- Source repositories restricted to the repo's own remotes — no wildcards.
- Destinations enumerate only the namespaces and clusters required — no wildcard server or
  namespace unless the repo documents why.
- Cluster-resource allow-lists are as narrow as the workload permits; a platform project may be
  broad, a workload project must not be.
- Orphaned-resource warning enabled where the repo's convention sets it.
- RBAC follows least privilege: no wildcard verbs/resources without an explicit documented
  reason; no ability for a controller to escalate its own privileges.
