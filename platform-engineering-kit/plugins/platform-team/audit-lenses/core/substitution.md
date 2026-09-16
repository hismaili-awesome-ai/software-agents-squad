# Configuration substitution
- **FAIL** a per-env value hardcoded into a shared manifest.
- **WARN** on a value in a shared manifest that merely *looks* environment-specific (a branch
  name, a concrete storage size, a non-default API server URL) — state which it is.
