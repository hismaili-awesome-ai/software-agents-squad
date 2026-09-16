# Secrets
- Secrets come from the repo's established mechanism (an external-secrets CR, a hook job that
  assembles the secret from cluster state, a sealed secret) and reference a store that uses
  workload identity rather than a static client secret where the provider supports it.
- CI definitions read credentials from the CI secret store, never from literals.
