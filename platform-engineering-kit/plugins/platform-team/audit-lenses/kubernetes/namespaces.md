# Namespace and ownership hygiene
- Every namespace a resource lands in is declared somewhere in the repo.
- Monitoring/observability labels present where metrics are expected.
- **Ownership and teardown labels present on hand-written resources.** Where the repo's cleanup
  script selects resources by label, a missing label silently breaks teardown — audit for it and
  flag inconsistent label values across the tree.
