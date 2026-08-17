# Improvement backlog

Self-improvement channel (see `docs/DESIGN.md`). Agents append proposed changes to their own
contracts here — they do **not** edit their own definitions (plugin agents don't hot-reload).
The maintainer reviews, applies, validates against `TESTING.md`, and releases.

Entry format:
```
### <id> — <title>
- Severity:   Critical | High | Medium | Low
- Target:     <agent or file>
- Proposed:   <the change, ideally as a diff>
- Rationale:  <why>
- Validates:  <TESTING.md scenario that proves it>
- Status:     open | applied | rejected
- Raised by:  <agent / review / session id>
```

---

## Status at v1

Like `platform-engineering-kit`, this kit's v1 was built **after** auditing both
`spring-boot-kit`'s and `platform-engineering-kit`'s own `IMPROVEMENTS.md` files, so their
fixes (Skill-tool/Write-tool consistency, Stage-0 preflight, scoped permissions, preloaded
skills, plugin-scoped skill ids, a single repo-root marketplace) are already incorporated in
the shipped agent definitions rather than pending as backlog items — see `docs/DESIGN.md`,
"What we carried forward."

No entries are seeded here yet. The items below are the known candidates for a v1
configuration audit (the same exercise the other two kits ran that produced their backlogs) —
run it once `TESTING.md`'s scenarios have executed end to end against a real CI platform, and
file findings here.

## Known candidates for a v1 audit pass (not yet filed as findings — do so after first real run)

- Confirm every agent whose body invokes a `devops-team:<skill>` actually has `Skill` in its
  `tools:` list (the class of bug spring-boot-kit's IMP-001 caught).
- Confirm `devops-qa` and `devops-auditor` both have `Write` in `tools:` (IMP-008's class of
  bug) — verified at authoring time, worth re-confirming after any edit.
- Confirm the `install-local.sh` permission list is scoped (prefix-based, e.g.
  `Bash(actionlint:*)`) rather than exact-match strings that break on flag variation — the same
  class of issue `platform-engineering-kit` already applied its fix for.
- Validate the `ephemeral-sandbox` classification signal (naming convention + confirmed
  teardown step) against real-world CI-platform environment-protection conventions (GitHub
  Actions `environments`, GitLab CI `environment:` blocks) — the signal list may need to grow,
  but only ever to add unambiguously-disposable patterns, never to loosen the `unknown`
  default.
- Decide whether `devops-team` and `platform-team` should share a single
  `authoritative-references` skill (there is real overlap — OWASP, RFCs, cloud-provider docs)
  or remain independently maintained per kit; today they are duplicated by design (each kit is
  self-contained per `docs/DESIGN.md`), which is a DRY trade-off worth revisiting once both
  kits have run against real projects.
