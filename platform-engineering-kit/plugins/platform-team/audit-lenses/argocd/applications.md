# Application hygiene
- Declares an explicit `project` — never the built-in `default` for platform resources. The single documented bootstrap exception (an app that *creates* its own project)
  is not a finding when the repo documents it as such.
- Sync/reconcile policy matches the repo's declared posture (auto-sync with prune and self-heal
  where the repo says so; manual sync where production safety depends on it).
- Cascading-delete finalizer present where the repo's teardown relies on it.
- `revisionHistoryLimit` set; sync options consistent with the repo's convention.
- `targetRevision` is a branch, tag or digest — never a floating `HEAD`.
