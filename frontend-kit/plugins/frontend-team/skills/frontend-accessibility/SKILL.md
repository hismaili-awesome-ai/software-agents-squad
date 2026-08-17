---
name: frontend-accessibility
description: Use when designing, implementing, specifying, or auditing accessibility for any frontend feature, in any stack. Encodes WCAG 2.2 AA operationalized as semantic-HTML-first, correct ARIA use, keyboard/focus discipline, contrast minimums, and motion-reduction — the accessibility baseline every pack (shared and stack-specific) builds on.
---

# Frontend accessibility

Ground claims in WCAG 2.2 (w3.org/TR/WCAG22), the ARIA Authoring Practices Guide, and MDN —
see `frontend-team:authoritative-references`. This skill is stack-agnostic; pack-specific
agents (React, Angular, ...) apply it through their own framework's idioms (e.g. Angular
CDK a11y utilities, React ref-based focus management) but the underlying bar is the same.

## Semantic HTML first
Use the native element with the behavior you need (`<button>` not a clickable `<div>`,
`<a href>` for navigation not action, `<nav>`/`<main>`/`<header>`/`<footer>` landmarks)
before reaching for ARIA. "No ARIA is better than bad ARIA" (ARIA Authoring Practices Guide).

## ARIA — only to fill a real gap
- Add `role`/`aria-*` only when semantic HTML can't express the state (e.g. a custom
  combobox). Never add `role="button"` to a `<div>` when `<button>` would just work.
- Every interactive control needs an accessible name (visible label, `aria-label`, or
  `aria-labelledby`) — never rely on placeholder text as the only label.
- Dynamic content that should announce changes uses `aria-live` (polite by default;
  assertive only for errors/urgent info).

## Keyboard
- Every interactive element reachable and operable via keyboard alone (Tab/Shift+Tab,
  Enter/Space, arrow keys for composite widgets per the ARIA APG pattern).
- Visible focus indicator on every focusable element — never `outline: none` without a
  replacement indicator.
- No keyboard traps (a modal must return focus on close; focus must not get stuck).
- Logical tab order — matches visual/reading order; avoid positive `tabindex`.

## Color & contrast
- Text: 4.5:1 minimum (normal), 3:1 (large text ≥18pt/14pt bold) — WCAG 2.2 SC 1.4.3.
- UI components/graphical objects: 3:1 against adjacent colors — SC 1.4.11.
- Never convey information (error, required, status) by color alone — pair with text/icon.

## Motion
- Respect `prefers-reduced-motion`: provide a reduced/no-motion variant for any non-essential
  animation — WCAG SC 2.3.3.

## Forms
- Every input has a programmatically associated label.
- Errors are associated with their field (`aria-describedby` or the framework equivalent)
  and announced, not just colored red.

## Testing
Automated (axe-core) catches structural issues (missing labels, contrast, ARIA misuse) — a
floor (roughly a third of WCAG issues), not a full audit. Manual keyboard-only and
screen-reader spot checks close the rest; flag them as out-of-scope for the automated QA
stage, not as "done."

## Checklist
- [ ] Semantic HTML used before any ARIA.
- [ ] Every interactive element has an accessible name and is keyboard-operable.
- [ ] Focus is visible; no traps; logical order.
- [ ] Contrast meets 2.2 AA for text and UI components.
- [ ] Motion respects `prefers-reduced-motion`.
- [ ] Forms: labeled inputs, associated error messages.
