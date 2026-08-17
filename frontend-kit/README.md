# frontend-kit

A self-contained, workspace-scoped Claude Code plugin that makes the `awesome-ai-setup`
vision **executable and testable** for frontend UI development — framework-agnostic at the
edges, framework-**specialized** where specialization actually pays off.

Instead of one generalist chat, it ships a pipeline of shared, accountable stages plus
**stack packs** — narrow agents that carry deep, curated knowledge of one framework
(React, Angular, and a generic-web fallback for everything else) — each on the cheapest
sufficient Claude tier, grounded in authoritative sources, communicating only through named
artifacts on disk.

## Why this isn't a straight port of spring-boot-kit

Spring Boot is one coherent stack; a single generic Architect/Implementer/Auditor can hold
its conventions. Frontend forks — React, Angular, Vue, Svelte don't just look different,
their security and accessibility footguns are genuinely different domains. So this kit
specializes exactly where that matters (Expert, Implementer, Auditor) and keeps everything
else — Preflight, Router, Specifier, Designer, Architect, QA, Triage — as shared, stack-blind
agents that dispatch to whichever pack `frontend-router` selects. See `docs/DESIGN.md` for
the full rationale and locked decisions.

## What's in the box

```
frontend-kit/
  README.md                     # this file
  TESTING.md                    # 6 validation scenarios: prompt → expected result → checklist
  IMPROVEMENTS.md                # self-improvement backlog (tier 2)
  install-local.sh               # registers the marketplace + enables the plugin in THIS repo only
  docs/
    PIPELINE.md                  # the artifact handoff contract between roles
    DESIGN.md                    # why it's shaped this way — locked decisions, rationale
    LOCAL-MODELS.md               # how to route cheap/deterministic roles to Ollama/MLX later
  .claude-plugin/marketplace.json
  plugins/frontend-team/
    .claude-plugin/plugin.json
    agents/
      shared:   frontend-preflight (0), frontend-router (0b),
                frontend-specifier, frontend-designer, frontend-architect,
                frontend-qa, frontend-triage
      generic-web fallback pack:  frontend-sme, frontend-implementer, frontend-auditor
      react pack:                 react-expert, react-implementer, react-auditor
      angular pack:                angular-expert, angular-implementer, angular-auditor
    skills:
      shared:   authoritative-references, frontend-design-system, frontend-conventions,
                frontend-accessibility, frontend-state-data, frontend-testing,
                frontend-findings-protocol
      pack-specific: react-conventions, angular-conventions
    commands:   frontend-feature.md (full pipeline), frontend-audit.md (auditor only),
                frontend-route.md (preview/force the routing decision only)
```

## The pipeline

| Stage | Agent(s) | Model / effort | Input → Output |
|---|---|---|---|
| 0 | `frontend-preflight` | sonnet / low | target repo → `docs/_workspace-profile.md` (refreshed) + `00-preflight.md` (stack, styling system, test runner, design-system facts, commands) |
| 0b | `frontend-router` | sonnet / low | workspace profile + task → `00-router.md` (which pack's Expert/Implementer/Auditor to dispatch) |
| 1 | `frontend-specifier` | sonnet / medium | request → `01-spec.md` (FR-*, acceptance criteria, NFR-*: a11y target, perf budget, breakpoints) |
| 2 | `frontend-designer` | sonnet / high | spec → `02-design.md` (layout, type, color w/ contrast, interaction states) + open questions. Depends on the installed `frontend-design:frontend-design` skill; falls back to `frontend-design-system` only after an explicitly validated check. |
| 3 | `frontend-architect` | **opus** / high | spec + design → `03-architecture.md` (component tree, state/data-flow, rendering strategy), ADRs, open questions |
| 4 | Pack **Expert** (`react-expert` \| `angular-expert` \| `frontend-sme`) | sonnet / medium | architecture + design → `04-tech-spec.md`, in idiomatic stack terms |
| 5 | Pack **Implementer** (`react-implementer` \| `angular-implementer` \| `frontend-implementer`) | sonnet / medium | tech-spec → code + tests |
| 6 | `frontend-qa` | sonnet / medium | impl + spec + design → `05-qa-report.md` + real Playwright screenshots + an axe-core a11y scan |
| 7 | Pack **Auditor** (`react-auditor` \| `angular-auditor` \| `frontend-auditor`) | **opus** / high | code → `06-audit-report.md` + `findings.yml` (accessibility/security/performance/design, each cited) |
| — | `frontend-triage` | sonnet / low | `findings.yml` → `07-remediation-plan.md` |

**Model rationale (cost-aware, principle #1):** opus reserved for Architect and every
Auditor — the two genuinely hard-to-get-wrong reasoning roles. Everything else runs on
sonnet, with a documented swap path to haiku/local in `docs/LOCAL-MODELS.md`.

## How it maps to the 9 workspace goals

| Goal | How the kit delivers it |
|---|---|
| 1. Manage cost | opus only for Architect + every Auditor; shared workspace-profile cache avoids re-probing the repo every feature; local-model swap doc |
| 2. Optimize context | orchestrator passes each subagent only its input artifact — never the whole conversation or repo |
| 3. Eliminate hallucination | `authoritative-references` skill (WCAG/MDN/framework docs) + QA/Auditor checking claims against sources, not memory |
| 4. Eliminate comment pollution | every Implementer defaults to zero comments; every Auditor flags noise and any "AI-generated" comment |
| 5. Quality code + docs | every stage emits a reviewable doc artifact alongside the code |
| 6. Respect principles | composition/YAGNI/DRY embedded in each pack's conventions skill; Auditor scores adherence |
| 7. Design deliberately | Designer + Architect produce visual direction, component diagrams, and ADRs at tailored depth |
| 8. Authoritative sources | allowlist skill + explicit never-cite list; Designer/Architect/Auditor cite official docs |
| 9. Auditable team | on-disk artifact contract (`docs/PIPELINE.md`) makes every handoff, including the routing decision, legible |

## Install

Two paths: **remote** (`npx`, install into any project from the hosted repo) or **local**
(workspace-scoped, for this repo).

### Remote install (`npx`)

```bash
npx git+<your-hosted-repo-url>
```

Registers the marketplace from the hosted repo root's `.claude-plugin/marketplace.json` and
installs `frontend-team@frontend-kit`. Flags: `--scope <user|project|local>`,
`--ref <branch|tag>`, `--repo <git-url>`, `-y/--yes`.

### Local install (this repo only)

```bash
bash frontend-kit/install-local.sh
```

Registers the local marketplace, enables the plugin project-scoped, and adds conservative
project-local permissions: scoped package-manager commands (`npm`/`yarn`/`pnpm`/`bun`/`npx`,
`ng`), hashing utilities for the workspace-profile fingerprint, and `WebFetch` for the
authoritative domains only.

> **Playwright:** `frontend-qa` installs `@playwright/test` as a devDependency on first run
> if it isn't already present, so it can take real screenshots and run an accessibility
> scan — expected one-time setup, not a bug.

### Manual install

```bash
claude plugin marketplace add ./frontend-kit
```

Then add to `.claude/settings.local.json`:
```json
{
  "enabledPlugins": { "frontend-team@frontend-kit": true },
  "permissions": {
    "allow": [
      "Bash(npm:*)", "Bash(yarn:*)", "Bash(pnpm:*)", "Bash(bun:*)", "Bash(npx:*)", "Bash(ng:*)",
      "WebFetch(domain:developer.mozilla.org)", "WebFetch(domain:www.w3.org)",
      "WebFetch(domain:react.dev)", "WebFetch(domain:angular.dev)"
    ]
  }
}
```

Restart Claude Code (or run `/plugin`) so the plugin, its 15 agents, and the three commands
load.

## Use

- **Full pipeline:** `/frontend-feature <describe the feature>` — runs Preflight and Router
  first, stops for your answers on any routing/design/architecture open questions, then runs
  the selected pack's Expert/Implementer/Auditor plus the shared QA/Triage stages. Never
  commits.
- **Audit only:** `/frontend-audit <path or snippet>` — runs just the relevant pack's
  Auditor on existing code.
- **Preview the routing decision:** `/frontend-route <describe the task>` — runs only
  Preflight + Router, reports which pack would handle it, and stops. Useful in monorepos
  with more than one frontend target.

Artifacts land in the **target project** under `docs/pipeline/<feature>/`, plus the durable
`docs/_workspace-profile.md` at the repo root. See `docs/PIPELINE.md` for the full handoff
contract.

## Validate

Work through [`TESTING.md`](./TESTING.md): six scenarios (a React feature, the same feature
on Angular to prove the pack boundary, a design/architecture open-questions stop, an audit of
flawed React code, the generic-web router fallback, and comment-pollution cleanup).

## Uninstall

```bash
claude plugin marketplace remove frontend-kit
```

Then remove the `enabledPlugins` entry (and any permissions you no longer want) from
`.claude/settings.local.json`.
