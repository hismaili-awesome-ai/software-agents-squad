---
name: frontend-conventions
description: Use when structuring, reviewing, or specifying frontend components for a stack without a dedicated pack (the generic-web fallback). Encodes framework-agnostic component structure, prop typing, folder-by-feature, and styling discipline. Dedicated stacks should prefer their own pack conventions skill (react-conventions, angular-conventions) when one exists.
---

# Frontend conventions (generic-web)

Framework-agnostic baseline used by the **generic-web fallback pack** (`frontend-sme`,
`frontend-implementer`, `frontend-auditor`) — for a stack that doesn't yet have a dedicated
pack. If a dedicated pack exists for the detected framework, its own conventions skill
(`frontend-team:react-conventions`, `frontend-team:angular-conventions`, ...) takes
precedence; this skill exists so no stack is left with zero guidance.

## Component structure
- One component, one responsibility. Split when a component does layout AND business logic
  AND data-fetching.
- Colocate: component + its styles + its test (+ its stories, if Storybook is present) in
  one directory, not scattered by file type (`components/`, `styles/`, `tests/` top-level
  split).
- Presentational vs. container split only where state/data-fetching complexity actually
  warrants it — don't force it on a trivial component (YAGNI).

## Props / typing
- Explicit typed props for every component's public interface (TypeScript if the repo is
  TS); no `any`. Prefer an explicit union (`variant: 'primary' | 'secondary'`) over booleans
  that multiply (`isPrimary`, `isLarge`...).
- Required vs. optional props reflect real usage; don't default everything to optional out
  of laziness.

## State placement
See `frontend-team:frontend-state-data` for the decision framework — the short version:
local first, lift only when siblings need it, global only when truly cross-cutting.

## Styling
- Match the detected system (Tailwind / CSS Modules / styled-components / plain CSS/Sass) —
  don't introduce a second styling approach into a codebase that already picked one.
- Use design tokens/theme values, never magic hex/px values, for anything `02-design.md`
  specifies as a token.

## Folder layout example (adjust to the detected framework's own convention)
```
src/features/<feature>/
  <Component>.ext
  <Component>.module.css   (or a styled variant, or a Storybook story)
  <Component>.test.ext
  useSomething.ext          (extracted logic, if the framework has that concept)
```

## Naming
- Component files match the component name.
- Extracted reusable logic (hooks/composables/equivalent) is prefixed consistently with the
  framework's own convention (`use*` for React/Vue, etc.).

## Checklist
- [ ] One responsibility per component; split when it's doing layout + logic + fetching.
- [ ] All public props typed; no `any`.
- [ ] Styling matches the codebase's existing system; tokens used, not magic values.
- [ ] Colocated by feature, not scattered by file type.
