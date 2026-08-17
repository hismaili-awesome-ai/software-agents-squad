---
name: authoritative-references
description: Use whenever a technical, accessibility, or design-system claim needs a citation, or when deciding whether a source is trustworthy. Provides the allowlist of authoritative sources to cite and an explicit list of sources that must never be cited as authority.
---

# Authoritative references

Operating rule (workspace principle #3 and #8): **every load-bearing technical or
architectural claim must cite an authoritative source, or be marked `[ASSUMPTION]`.** Cite
official documentation, specifications, and primary references. **Never cite blogs, forum
answers, or unversioned tutorials as authority.** If you cannot source a claim from the
allowlist, say so explicitly rather than presenting it as fact.

## Allowlist — cite these

| Domain / source | Use for | URL |
|---|---|---|
| MDN Web Docs | HTML/CSS/JS/Web API behavior | https://developer.mozilla.org |
| WCAG / WAI (W3C) | Accessibility success criteria | https://www.w3.org/WAI/, https://www.w3.org/TR/WCAG22/ |
| ARIA Authoring Practices Guide | Correct ARIA patterns for custom widgets | https://www.w3.org/WAI/ARIA/apg/ |
| web.dev | Performance, Core Web Vitals, best practices | https://web.dev |
| React docs | React (incl. hooks, Server Components) behavior | https://react.dev |
| Next.js docs | Next.js-specific conventions (App Router, rendering) | https://nextjs.org/docs |
| Angular docs | Angular behavior and conventions | https://angular.dev |
| Vue docs | Vue behavior and conventions (generic-web pack) | https://vuejs.org |
| Svelte/SvelteKit docs | Svelte behavior (generic-web pack) | https://svelte.dev, https://kit.svelte.dev |
| TC39 proposals/spec | JavaScript language behavior | https://tc39.es |
| WHATWG HTML spec | HTML semantics | https://html.spec.whatwg.org |
| Can I Use | Browser support data | https://caniuse.com |
| OWASP Cheat Sheet Series | Client-side security (XSS, CSP, etc.) | https://cheatsheetseries.owasp.org |
| RFC editor | Wire/format standards | https://www.rfc-editor.org |

Prefer, in order: the project's own `references/` material or Context7 → the official docs
above → specs/RFCs. Match the **version** to the project (from `docs/_workspace-profile.md`
— e.g. React 18 vs. 19, Angular 17 vs. 18); an answer for a different major version can be
wrong.

## NON-authoritative — never cite as authority

- Personal or company **blogs** (including well-known ones).
- **Medium, dev.to, CSS-Tricks, DZone** and similar tutorial aggregators.
- **Stack Overflow / forum / Reddit / Discord** answers.
- **Unversioned tutorials** or posts with no stated framework version.
- **AI/model memory** — including your own — presented as fact without a source.
- LLM-generated summaries of docs (cite the doc, not the summary).

If the only source you can find for a claim is on this list, treat the claim as
**unverified**: mark it `[ASSUMPTION]`, note that it needs confirmation against official
docs, and do not let a downstream role rely on it as settled.

## How to cite

- Link the specific page/section, not just the domain: `React docs — Rules of Hooks
  (react.dev/reference/rules/rules-of-hooks)`.
- For WCAG, name the success criterion: `WCAG 2.2 SC 1.4.3 Contrast (Minimum)`.
- For MDN, name the page: `MDN — <button>: The Button element`.
- For RFCs, give the number and section: `RFC 9457 §3`.
