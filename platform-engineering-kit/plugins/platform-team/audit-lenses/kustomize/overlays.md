# Kustomize layering and overlays
- Overlays reference their base; patches are strategic-merge or JSON patches, never full
  resource redefinitions.
- **Distinguish a base default from a leaked environment value.** A base carrying one safe
  default that every overlay patches is the sanctioned pattern — a CRD field often must be
  syntactically present for the base to render standalone. That is **not** a finding. The finding
  is a per-environment value hardcoded into a manifest that the repo's convention says must be
  substituted.
- A resource file not referenced by its index (`kustomization.yaml` or equivalent) is **not
  deployed**. Check the index before concluding a manifest is live; a deliberately parked file is
  a WARN at most, an accidentally unreferenced new file is a FAIL.
