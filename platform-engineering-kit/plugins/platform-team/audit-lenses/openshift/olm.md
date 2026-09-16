# OLM operator lifecycle
- Catalog `source` / `sourceNamespace` correct for the vendor.
- Channel pinned to a **versioned** channel where the product offers one; a floating channel is
  a WARN unless the product has no versioned channel, in which case the version must be pinned
  another way (a starting CSV).
- Install-plan approval matches the declared policy. If the guidance contradicts itself, report
  the contradiction as a finding against the documentation rather than picking a side.
- The manifest is valid for the repo's declared target platform version.
