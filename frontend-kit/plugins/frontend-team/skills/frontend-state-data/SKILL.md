---
name: frontend-state-data
description: Use when deciding where UI state should live or how to fetch/cache remote data, for any stack. Encodes the local-vs-lifted-vs-global decision framework and the server-state-is-not-UI-state principle shared across the Architect and every pack's Expert.
---

# Frontend state & data

Stack-agnostic decision framework. Pack-specific agents apply it through their own
framework's primitives (React `useState`/Context, Angular signals/services, Vue
`ref`/`provide`) but the reasoning is the same.

## Where state lives
1. **Local** (component state) — default. If only one component reads/writes it, keep it
   there.
2. **Lifted** — when 2+ sibling components need it, lift to their nearest common ancestor.
   Don't lift further than necessary.
3. **Global** (context/store/service) — only for genuinely cross-cutting state (auth
   session, theme, feature flags) or state read by distant, unrelated parts of the tree. A
   global store for a value only two adjacent components use is over-engineering.

Prefer composition (passing data/children down) over reaching for a global store to avoid
prop-drilling 2–3 levels — that's what colocated composition solves without new machinery.

## Server/remote state is not the same as UI state
Data fetched from an API has its own lifecycle (loading/error/stale/refetch/cache) that a
generic state store models poorly. Prefer a dedicated data-fetching/caching mechanism (e.g.
TanStack Query, SWR, or the framework's native data layer) over hand-rolling
fetch+local-state+effect for anything beyond a single one-off call. Keep server-state and
client-only UI state in separate mechanisms; don't shove fetched data into the same store as
UI toggles.

## Avoiding waterfalls
- Fetch what a view needs in parallel, not serially, unless a later fetch genuinely depends
  on an earlier result.
- Colocate a fetch with the component that needs the data where the framework supports it
  (avoid over-centralizing all fetches at the top of the tree "just in case").

## Derived state
Don't store what can be computed. If a value is a pure function of other state/props,
compute it during render (or via a memoized selector/computed signal), don't sync it into
its own state slot with an effect — a common source of stale-state bugs.

## Checklist
- [ ] State lives at the narrowest scope that satisfies its consumers.
- [ ] Server/remote state uses a dedicated fetching/caching mechanism, not ad hoc
      fetch+effect.
- [ ] No derived value is duplicated into its own state.
- [ ] Independent fetches run in parallel, not serially.
