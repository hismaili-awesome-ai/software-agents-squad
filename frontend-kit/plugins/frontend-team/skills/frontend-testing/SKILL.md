---
name: frontend-testing
description: Use when writing or reviewing frontend tests, or when following a test-first workflow, for any stack. Covers the Testing-Library philosophy (behavior over implementation), the unit/component/e2e/a11y pyramid, and test-naming discipline shared across every pack.
---

# Frontend testing

Ground claims in the detected test runner's docs and axe-core's docs — see
`frontend-team:authoritative-references`.

## Test what the user experiences, not implementation details
Query by role/label/text — the way a user or assistive tech finds the element — not by
class name or a test id as a first resort. A test id (`data-testid`) is a last resort when
no accessible query exists; reaching for it often signals a missing accessible name — fix
that first.

## Pyramid
1. **Unit** — pure functions, extracted logic (hooks/composables/services) in isolation
   (mock external deps). Fastest, most of them.
2. **Component** — the framework's testing-library equivalent renders a component, asserts
   on behavior (what the user sees/can do), not internals.
3. **E2E** — Playwright/Cypress, drives the real app through a browser, for critical user
   flows only (not every component — that's what tier 2 is for).
4. **Accessibility** — an axe-core scan on rendered output, as an automated floor alongside
   the above tiers, not a separate afterthought.

## Test-first where practical
For logic (hooks/composables/services/pure functions): red (failing test) → green (minimum
code) → refactor, per acceptance criterion. For visual components, test-first still means
"write the assertion for the behavior before the markup," even if exact styling is iterated
after.

## Test naming and structure
- Name the behavior: `rejectsInvalidEmail`, `showsErrorOnSubmitFailure` — not `test1` or the
  method name.
- Arrange-Act-Assert; one behavior asserted per test.
- Mock at the boundary (network, timers) — don't mock the component under test's own
  internals.

## Checklist
- [ ] Queries use role/label/text, not class names or test-id-first.
- [ ] Every acceptance criterion has a test; logic tests were written before the
      implementation.
- [ ] E2E reserved for critical flows, not every component.
- [ ] An axe-core scan runs against rendered output as part of the pyramid, not skipped.
