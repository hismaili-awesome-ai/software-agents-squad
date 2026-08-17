# Improvement backlog

Tier-2 self-improvement channel (see `docs/DESIGN.md`). Agents append proposed changes to
their own contracts here — they do **not** edit their own definitions (plugin agents don't
hot-reload). The maintainer reviews, applies, validates against `TESTING.md`, and releases.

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

## Seeded from the v1 build

### IMP-001 — generic-web Expert told to lean on WebFetch without the tool
- Severity: High
- Target: `plugins/frontend-team/agents/frontend-sme.md`
- Proposed: add `WebFetch` to `tools:` and preload `frontend-team:authoritative-references`.
- Rationale: the fallback Expert has no curated conventions skill for an unrecognized
  framework, so its mandate said to look up official docs live — but the tool wasn't
  granted. Same bug class as spring-boot-kit's IMP-001/IMP-008 (an agent told to do
  something it has no tool for).
- Validates: Scenario 5 (router fallback) — the generic-web Expert should be able to ground
  a claim in a live doc lookup rather than recalling it from memory.
- Status: applied (caught and fixed during the v1 build, before shipping)
- Raised by: v1 build self-review

---

## Open — not yet built

### IMP-002 — No React Native or Capacitor pack yet
- Severity: Medium
- Target: new agents (`react-native-expert/implementer/auditor`,
  `capacitor-expert/implementer/auditor`) + `frontend-router`'s pack table
- Proposed: build these as the next packs. They're the harder test of the pack boundary —
  not web targets, so `frontend-qa`'s Playwright-screenshot mechanism doesn't apply as-is
  (needs a simulator/Metro or an Expo web target), and the Auditor's lens shifts from
  XSS/CORS to native permissions, WebView JS-bridge exposure, and deep-link validation.
- Rationale: named explicitly in the original request as target stacks; deferred out of v1
  to validate the pack mechanism on two web stacks first (decision #3 in `docs/DESIGN.md`).
- Validates: a new TESTING.md scenario once built, analogous to Scenario 1/2 but for a
  non-web target.
- Status: open
- Raised by: docs/DESIGN.md roadmap

### IMP-003 — `docs/_workspace-profile.md` staleness mechanism unvalidated end-to-end
- Severity: Medium
- Target: `frontend-preflight.md`
- Proposed: run a real scratch project through two consecutive `/frontend-feature` calls —
  a trivial second feature with no dependency changes — and confirm the second run reuses
  the cached profile (no full re-probe) while still refreshing the per-feature
  `00-preflight.md`. Confirm a deliberate `package.json` change triggers a *targeted*
  refresh, not a blanket one.
- Rationale: the mechanism is specified in `docs/DESIGN.md`/`frontend-preflight.md` but
  hasn't been exercised against a real repo yet.
- Validates: new TESTING.md scenario (not yet written).
- Status: open
- Raised by: v1 build self-review

### IMP-004 — Router judgment calls (monorepo ambiguity) unvalidated
- Severity: Low
- Target: `frontend-router.md`
- Proposed: build a scratch monorepo with both a React app and an Angular app and confirm
  `frontend-router` actually stops with an open question rather than guessing one.
- Rationale: Scenario 5 in `TESTING.md` validates the *fallback* path; the *ambiguous-target*
  path is still unexercised.
- Validates: a new TESTING.md scenario (not yet written).
- Status: open
- Raised by: v1 build self-review
