# State and providers
- **Remote state with locking, and no state in Git.** A committed `terraform.tfstate` is a
  secret leak as well as a correctness problem — it holds resource attributes verbatim,
  including generated passwords. Treat it as committed secret material.
- **`.terraform.lock.hcl` belongs in the repository.** It is the provider pin, not generated
  noise; its absence means two runs of the same commit can resolve different provider versions.
- **Provider and module version constraints are pinned** to at least a minor with `~>`. An
  unconstrained provider is a change nobody in this repository authored.
- **A local backend is not a finding in an example or test fixture** the repo documents as such.
  It is a finding in anything that provisions shared infrastructure.
- **State is per-environment.** One state file spanning environments means a plan for one can
  destroy another; check the backend key against the repo's environment convention.
