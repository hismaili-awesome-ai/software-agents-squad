---
name: react-conventions
description: Use when structuring, reviewing, or specifying React components, hooks, or state — including Next.js/Remix meta-framework conventions. Encodes function-component-only, Rules of Hooks, Server/Client Component boundaries, and current idiomatic patterns the react pack must follow.
---

# React conventions

Authoritative baseline for how React code is written in the `react` pack. Cite `react.dev`
(and the relevant meta-framework's official docs) when a downstream artifact needs a source
— see `frontend-team:authoritative-references`.

## Components

- **Function components only.** No class components in new code.
- One component, one responsibility. Split when a component does layout AND data-fetching
  AND business logic.
- Props are explicit and typed (TypeScript interface if the repo is TS); prefer a
  discriminated union (`variant: 'primary' | 'secondary'`) over a pile of booleans that
  multiply (`isPrimary`, `isLarge`, `isDisabled`...).

## Rules of Hooks

- Hooks are called **unconditionally, at the top level** of a component or custom hook —
  never inside a condition, loop, or nested function/callback.
- Custom hooks are named `useX` and extracted whenever logic is reused across components or
  a component's non-render logic gets dense enough to obscure the JSX.
- Every `useEffect` synchronizes with an external system (DOM, subscription, network) — it is
  not a place to compute derived state. If a value is a pure function of props/state,
  compute it during render (or memoize it), don't `useState` + `useEffect` to mirror it — a
  classic source of stale-state bugs and unnecessary re-renders.
- Don't suppress `eslint-plugin-react-hooks`'s `exhaustive-deps` rule without a comment
  stating the specific reason; a missing dependency is a common bug source, not a lint
  nuisance.

## Lists and keys

`key` is a **stable, unique identifier from the data** — never the array index for a list
that can reorder, filter, or have items inserted/removed. An index key silently corrupts
component state and can produce visible UI bugs on reorder.

## State and data-fetching

- Local state first; lift only when siblings need it; global (Context or a store) only for
  genuinely cross-cutting state. See `frontend-team:frontend-state-data`.
- Server/remote state uses a dedicated fetching/caching library (TanStack Query, SWR, or the
  meta-framework's native data layer) rather than hand-rolled `fetch` + `useState` +
  `useEffect` for anything beyond a single one-off call.

## Server/Client Components (meta-framework with that distinction)

If the repo uses a framework with Server Components (e.g. Next.js App Router):
- Default to Server Components; add `'use client'` only where interactivity, browser APIs,
  or hooks require it — a component that doesn't need any of those doesn't need the
  directive.
- Keep the Client Component boundary as narrow as possible (mark the interactive leaf, not
  its whole ancestor tree) to keep the client bundle small.

## Memoization

`useMemo`/`useCallback`/`React.memo` are **targeted fixes for a demonstrated re-render
cost**, not a default wrapper applied to every component/value. Unjustified memoization adds
complexity and can itself cause bugs (stale closures) without a measured benefit.

## Styling

Match the detected system (Tailwind / CSS Modules / styled-components / plain CSS) — don't
introduce a second styling approach into a codebase that already picked one. Use design
tokens, never magic hex/px values, for anything `02-design.md` specifies as a token.

## Testing

React Testing Library: query by role/label/text (what a user or assistive tech perceives),
not by class name or test-id as a first resort. Test behavior, not implementation.

## Checklist

- [ ] Function components only; hooks called unconditionally at the top level.
- [ ] `key` props are stable identifiers, never array index on a mutable list.
- [ ] Every `useEffect` synchronizes an external system, not derived state.
- [ ] Memoization is justified by a real re-render cost, not applied by default.
- [ ] Server/Client Component boundaries are as narrow as possible (if applicable).
- [ ] Styling uses the codebase's existing system and tokens.
