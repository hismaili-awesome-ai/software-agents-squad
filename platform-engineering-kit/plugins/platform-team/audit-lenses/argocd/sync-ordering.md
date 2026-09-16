# Sync-wave ordering

- `argocd.argoproj.io/sync-wave` is present where the repo's convention requires it, and the
  documented order holds.
- **Scope rule — never compare ordering values across independent sync operations.** Waves order
  resources *within a single sync*. Child manifests that are resources of a parent application
  are ordered by their waves. Applications created directly by a **generator** are not resources
  of any parent sync — the wave on the generated template is inert for cross-application
  ordering, and comparing it against another generator's children is invalid. Ordering between
  such sets comes from the waves on the *generator resources themselves* and from
  retry/self-heal on dependent apps. Before flagging an ordering value, confirm it actually
  governs the ordering you claim; when unsure, downgrade to a nit — never assert CRITICAL.
- **FAIL** a run-once Job lacking a hook annotation plus a hook-delete policy.
- Retry/backoff used as the ordering mechanism between dependent applications is a legitimate
  design, not a missing gate — do not recommend adding wait jobs or sync gates on top of it.
