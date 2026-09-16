# Chart hygiene
- **A chart that cannot render with its defaults is not broken.** A chart guarding on `required`
  input is correct Helm; the finding is a chart that has no `ci/*-values.yaml` and no documented
  exclusion, so nothing ever renders it. See the render gate's handling of `HELM_SKIP_CHARTS`.
- **Dependencies are pinned and locked.** A subchart `version` range with no `Chart.lock`
  committed means two renders of the same commit can differ; that is a supply-chain finding, not
  a style one.
- **`values.yaml` holds defaults, not environment values.** A value that varies per environment
  belongs in the per-environment values file the repo's convention names. A safe default in
  `values.yaml` that every environment overrides is the sanctioned pattern and not a leak — the
  same discrimination as a Kustomize base default.
- **Never a secret in `values.yaml`**, including a "placeholder" that looks real. Values files
  are rendered into release history and are readable to anyone with release access.
- **Hooks carry a delete policy.** A `helm.sh/hook` without `hook-delete-policy` accumulates
  objects across upgrades; a run-once Job without one wedges the next release.
- **Do not flag templating style.** Indentation helpers, `include` versus `template`, and
  whitespace chomping are conventions; judge them only against what the chart already does.
