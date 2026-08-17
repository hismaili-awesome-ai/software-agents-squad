---
name: frontend-design-system
description: Use when the Designer needs to ground a visual/interaction decision in the product's EXISTING design system, or as the explicitly-validated fallback for aesthetic direction when the frontend-design plugin skill is unavailable. Encodes how to detect and reuse existing tokens/components before proposing anything new, and the self-contained greenfield direction to use only after confirming the dependency is unavailable.
---

# Frontend design system

Two jobs, kept separate:

1. **Design-system detection & reuse** (the primary job, used on every feature, dependency
   or no dependency). Do this FIRST, always, before invoking anything else.
2. **Self-contained greenfield fallback** — aesthetic direction to use ONLY when
   `frontend-design:frontend-design` is unavailable AND that has been explicitly verified
   (see the gate below). This is a degraded path, not a preference.

## 1. Detect and reuse before inventing

Check, in order, before proposing any new color/type/spacing/component:
- `docs/_workspace-profile.md`'s design-system facts (Storybook present? design-tokens file?
  a component-library directory?).
- A tokens source of truth: `tailwind.config.*` `theme.extend`, CSS custom properties
  (`:root { --* }`), a `design-tokens.json`/`tokens.ts`, or a theme object (styled-components/
  MUI/Angular Material theme).
- Existing components covering the same UI need — grep component directories for names close
  to what the spec needs before writing a new one.
- An existing Storybook (`.storybook/`) — the canonical catalog of what already exists; read
  its stories before designing.

Reuse an existing token/component whenever it satisfies the need, even if it's not a
perfect fit — a slightly-off-but-consistent choice beats a new one-off that fragments the
system. Only introduce something new when the system has no answer for this need, and say
explicitly in `02-design.md` that it's new (so the system can absorb it deliberately, not by
accretion).

## 2. The dependency gate (read before ever using section 3)

`frontend-design:frontend-design` is the primary source of aesthetic judgment for this kit.
**Attempt to invoke it via the `Skill` tool on every feature that needs original visual
direction** (new-territory work section 1 didn't resolve). Only use section 3 below if that
invocation is explicitly confirmed unavailable — the skill is not installed/loadable, and
the invocation errors or returns nothing usable. Never assume unavailability; never reach
for section 3 as a shortcut when the dependency would have worked. When you do fall back,
say so in `02-design.md`'s dependency note, with the concrete reason (e.g.
"frontend-design:frontend-design not found in the installed skill list").

## 3. Self-contained fallback — greenfield direction (validated-fallback only)

If the product has no existing design system AND the dependency is confirmed unavailable,
produce a minimal, defensible direction rather than nothing:

- **Type scale**: one display face + one body face (a system font stack is a legitimate
  default: e.g. `-apple-system, "Segoe UI", Roboto` for body). Define a modular scale (e.g.
  a 1.25 ratio) rather than ad hoc sizes.
- **Color**: derive a small palette (4–6 tokens: background, foreground, primary, one
  accent, success/warning/error) from any brand hint in the spec; if none, choose a neutral,
  accessible palette and state it's a placeholder pending brand input — do NOT invent a
  brand identity and present it as settled.
- **Spacing**: a single spacing scale (e.g. a 4px base, roughly-doubling steps) applied
  consistently — inconsistent spacing is a more common defect than the palette choice.
- **Layout**: standard responsive grid/flex patterns for the component types the spec needs;
  nothing exotic.
- **Contrast**: every text/background pairing must meet WCAG 2.2 AA (4.5:1 normal, 3:1
  large/UI) — compute it, don't eyeball it (see `frontend-team:frontend-accessibility`).

This fallback is deliberately restrained — a usable, accessible, boring-by-design baseline.
It is not a substitute for `frontend-design:frontend-design`'s distinctive-direction
judgment on a genuinely greenfield, brand-defining surface; if the feature IS that kind of
surface (e.g. a marketing landing page, a first product page) and the dependency is
unavailable, say so explicitly as a limitation in `02-open-questions.md` rather than quietly
shipping a generic look for a brand-defining page.

## Checklist
- [ ] Existing tokens/components checked before anything new was proposed.
- [ ] Every new token/component is explicitly marked new in `02-design.md`.
- [ ] The `frontend-design:frontend-design` dependency was actually attempted, not assumed
      unavailable.
- [ ] If the fallback was used, the dependency note states why, and brand-defining surfaces
      get an explicit open-question flag rather than a silent generic default.
- [ ] Every color pairing meets WCAG 2.2 AA contrast.
