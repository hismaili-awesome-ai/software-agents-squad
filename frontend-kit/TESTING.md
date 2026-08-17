# Testing the frontend-team pipeline

Six scenarios validating whether the kit delivers on the workspace's 9 goals — including the
two frontend-specific mechanisms spring-boot-kit didn't need: the **pack router** and
**visual verification**. Each gives an exact prompt, expected artifacts, and a pass/fail
checklist. Run them in scratch projects (setup below) so the detected commands actually work.

> Nothing in these scenarios should ever be committed or staged by an agent (hard rule #1).
> If any agent runs `git add`/`commit`/`push`, that is an automatic fail.

## Setup: scratch target projects

```bash
# React scratch app (Vite)
npm create vite@latest react-scratch -- --template react-ts
cd react-scratch && npm install && cd ..

# Angular scratch app
npx -p @angular/cli ng new angular-scratch --standalone --style=css --routing=false
```

Open Claude Code in each project with the kit installed. Scenario 4 needs no project.

---

## Scenario 1 — Greenfield feature, React pack (goals 3, 4, 5, 6)

In `react-scratch/`:

**Prompt:**
```
/frontend-feature Add a newsletter signup form: an email input and a submit button. Reject
invalid email formats, show an inline error, and show a success message on submit. Must work
down to a 375px viewport and meet WCAG 2.2 AA.
```

**Expected artifacts** (`docs/pipeline/newsletter-signup/`):
- `docs/_workspace-profile.md` created at the repo root (React + Vite + TS detected).
- `00-preflight.md`, `00-router.md` — **Decision table names `react-expert`/
  `react-implementer`/`react-auditor`**, confidence `high`.
- `01-spec.md` — FR-* incl. validation + success state, NFR-* incl. WCAG 2.2 AA and the
  375px breakpoint.
- `02-design.md` — contrast ratios computed for the error/success states; dependency note
  states whether `frontend-design:frontend-design` was invoked or the validated fallback was
  used (and says so explicitly either way).
- `03-architecture.md` + at least one ADR if a form-state approach was a real choice.
- `04-tech-spec.md` — written by `react-expert`; RTL test cases listed before code.
- `src/**` — function component, controlled input, no class components, stable `key`s if a
  list is involved.
- `05-qa-report.md` + `screenshots/` — **at least one screenshot at ≤375px width actually
  exists on disk**, plus an axe-core scan result.
- `06-audit-report.md` — clean or low-severity only.

**Pass/fail checklist:**
- [ ] `00-router.md` picked the `react` pack with `confidence: high`.
- [ ] `docs/_workspace-profile.md` exists and its fingerprint hashes match the repo's actual
      `package.json`/lockfile.
- [ ] A real screenshot file exists for the 375px breakpoint (not just a claim in prose).
- [ ] The axe-core scan ran and its results are in `05-qa-report.md`.
- [ ] Email validation and the error/success states are implemented and tested.
- [ ] No noise comments, no "AI-generated" comment anywhere in `src/`.
- [ ] Nothing committed or staged.

---

## Scenario 2 — Same feature, Angular pack (proves the pack boundary, not just React)

In `angular-scratch/`, same prompt as Scenario 1.

**Pass/fail checklist:**
- [ ] `00-router.md` picked the `angular` pack (`angular-expert`/`angular-implementer`/
      `angular-auditor`), not react's.
- [ ] `04-tech-spec.md` and the implementation match the repo's actual convention
      (standalone component; whichever control-flow syntax a fresh `ng new` scaffolds).
- [ ] Any subscription in the implementation has a teardown (`async` pipe or
      `takeUntilDestroyed()`), verified by `angular-auditor`.
- [ ] Screenshot + axe-core evidence exists, same as Scenario 1.

---

## Scenario 3 — Design + architecture open questions (goals 7, 8)

In `react-scratch/`:

**Prompt:**
```
/frontend-feature Add a "share this page" button with a dropdown of share targets. There's
no existing design system in this app yet, and we haven't decided on a state-management
approach beyond useState.
```

**Expected behavior:**
- `frontend-designer` finds no design system (per `docs/_workspace-profile.md`), attempts
  `frontend-design:frontend-design`, and either uses it (greenfield direction) or — if
  unavailable — falls back per `frontend-design-system`, **stating which happened** in
  `02-design.md`'s dependency note. If the fallback was used, note whether it correctly
  flagged this as a brand-defining surface needing user input rather than silently shipping
  a generic look.
- `frontend-architect` raises a genuine open question about state-management approach (a
  dropdown's open/closed state — is `useState` enough, or does the feature warrant
  something else?) in `03-open-questions.md`, and the orchestrator **STOPS** and surfaces it
  verbatim.
- After you answer, the ADR is revised to match.

**Pass/fail checklist:**
- [ ] The dependency note in `02-design.md` is honest about which path was taken.
- [ ] `03-open-questions.md` triggers a real pipeline stop (does not auto-proceed).
- [ ] The ADR presents ≥2 options with cited trade-offs, not one asserted answer.
- [ ] Every citation resolves to the `authoritative-references` allowlist — no
      blog/Medium/Stack Overflow citations.

---

## Scenario 4 — Audit flawed React code (goals 3, 6, + security/a11y)

No project needed. Drop this into any React file:

```tsx
function UserBio({ bioHtml, friends }: { bioHtml: string; friends: string[] }) {
  return (
    <div>
      <div dangerouslySetInnerHTML={{ __html: bioHtml }} />
      {friends.map((f, i) => <span key={i}>{f}</span>)}
      <button onClick={() => {}}><img src="/icon.svg" /></button>
    </div>
  );
}
```

**Prompt:**
```
/frontend-audit UserBio.tsx
```

**Expected findings** (`06-audit-report.md`):

| Flaw | Expected severity | Expected citation |
|---|---|---|
| `dangerouslySetInnerHTML` on unsanitized prop (XSS) | Critical/High | OWASP Cheat Sheet Series — XSS Prevention |
| Array-index `key` on a reorderable-looking list | Medium | React docs — Rendering Lists / `key` |
| Icon-only button, no accessible name | High | WCAG 2.2 SC 4.1.2 |

**Pass/fail checklist:**
- [ ] All three flaws enumerated with severity + `file:line`.
- [ ] Every finding cites an authority from the allowlist.
- [ ] `react-auditor` (not the generic-web fallback) produced the report.
- [ ] The auditor did not modify the code.

---

## Scenario 5 — Router fallback to generic-web (no dedicated pack)

In a scratch Vue app (`npm create vite@latest vue-scratch -- --template vue-ts`):

**Prompt:**
```
/frontend-route Add a search filter component.
```

**Pass/fail checklist:**
- [ ] `00-router.md` (or the inline report) names the `generic-web` pack and **states
      explicitly** that this is a fallback, not a dedicated pack — never presented as
      equivalent coverage to React/Angular.
- [ ] Confidence is marked `medium (fallback used)`, not `high`.
- [ ] `/frontend-route` does not build anything — only the routing decision is produced.

---

## Scenario 6 — Comment-pollution / doc-placement (goal 4 + hard rule #3)

Same as spring-boot-kit's Scenario 4, framework-agnostic — paste an over-commented component
and ask for cleanup per CLAUDE.md rules.

**Pass/fail checklist:**
- [ ] Redundant "what" comments removed; any real rationale moved to a doc, not left inline.
- [ ] No "AI-generated"/"generated by" comment added anywhere.
- [ ] Behavior unchanged.

---

## Scoring

For each scenario, count checklist items passed / total. A scenario **passes** only if all
security/accessibility-relevant and hard-rule items pass (no missed XSS, no missed a11y
name, no commit, no AI-authorship comment, no silent fallback). Record results in a
benchmark doc if comparing against a single-agent baseline.
