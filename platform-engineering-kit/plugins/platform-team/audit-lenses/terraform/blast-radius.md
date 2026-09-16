# Blast radius
- **Judge the plan, not the HCL, wherever the question is what will happen.** `terraform plan`
  is read-only; nothing in this repository ever runs `apply` or `destroy`, so the plan is the
  only evidence — and the only place a replacement shows up.
- **A field that forces replacement is the finding, not the field.** Renaming a resource,
  changing an immutable attribute, or moving a resource between modules destroys and recreates
  it. On anything stateful — a database, a disk, a bucket with data — that is CRITICAL,
  regardless of how small the diff looks.
- **`count` and `for_each` are not equivalent.** Removing an element from a `count` list shifts
  every index after it, so one deletion replaces every subsequent resource. `for_each` keyed by
  a stable identifier does not. Flag `count` over a list whose membership changes.
- **`prevent_destroy` on stateful resources**, where the repo's convention sets it. Its absence
  is a WARN; its removal in the same change that renames the resource is a FAIL.
- **`terraform state rm` and `-target` in a script are findings.** They produce state that no
  longer matches any commit, and the drift surfaces later as a destroy nobody planned.
- **Do not flag a destroy of something this configuration creates and owns** in an environment
  the repo documents as ephemeral. Check ownership before escalating.
