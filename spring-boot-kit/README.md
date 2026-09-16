# spring-boot-kit

A self-contained, workspace-scoped Claude Code plugin that makes the `awesome-ai-setup` vision **executable and testable** for one concrete stack: **Java + Spring Boot + Spring Data JPA + Spring Security (Maven)**.

Instead of one generalist chat, it ships a **pipeline of six narrow, accountable agents** — Specifier → Architect → SME → Implementer → QA → Auditor — each on the cheapest sufficient Claude tier, grounded in authoritative sources, communicating only through named artifacts on disk.

## What's in the box

```
spring-boot-kit/
  README.md                     # this file
  TESTING.md                    # 4 validation scenarios: prompt → expected result → checklist
  install-local.sh              # registers the repo-root marketplace + enables the plugin in THIS repo only
  docs/
    PIPELINE.md                 # the artifact handoff contract between roles
    LOCAL-MODELS.md             # how to route cheap/deterministic roles to Ollama/MLX later
  plugins/spring-boot-team/
    .claude-plugin/plugin.json
    agents/    spring-preflight (stage 0) + spring-{specifier,architect,sme,implementer,qa,auditor}.md + spring-triage (router)
    skills/    spring-boot-conventions, spring-data-jpa, spring-security, spring-testing, authoritative-references, spring-findings-protocol
    commands/  spring-feature.md (full pipeline), spring-audit.md (auditor only)
```

## The six agents

| Agent | Model / effort | Input → Output |
|---|---|---|
| `spring-preflight` (stage 0) | sonnet / low | target repo → `00-preflight.md` (build tool, build root/module, test commands, container engine, Testcontainers env) |
| `spring-specifier` | sonnet / medium | request → `01-spec.md` (scope, actors, `FR-*`, acceptance criteria, `NFR-*`, out-of-scope) |
| `spring-architect` | opus / high | spec → `02-architecture.md` (C4 + HLD/LLD), `adr/ADR-*.md`, `02-open-questions.md` |
| `spring-sme` | sonnet / medium | architecture → `03-tech-spec.md` (entities, repos, services, controllers, DTOs, validation, test plan) |
| `spring-implementer` | sonnet / medium | tech-spec → code + tests in `src/` (TDD, tests first) |
| `spring-qa` | sonnet / medium | impl + spec + design → `04-qa-report.md` (criteria met? tests pass? violations) |
| `spring-auditor` | opus / high | impl → `05-audit-report.md` (security/OWASP, SOLID/DDD, each finding cites an authority) |
| `spring-triage` (router) | sonnet / low | `findings.yml` → `06-remediation-plan.md` (routes each finding to its owner; separates human-decision items) |

**Model rationale (cost-aware, principle #1):** opus is reserved for the two hardest reasoning roles — design and security audit. Sonnet handles structured transformation and verification. `docs/LOCAL-MODELS.md` documents haiku and local Ollama/MLX as swap targets for the mechanical, deterministic steps.

## How it maps to the 9 workspace goals

| Goal | How the kit delivers it |
|---|---|
| 1. Manage cost | opus only for Architect + Auditor; sonnet elsewhere; local-model swap doc for the rest |
| 2. Optimize context | orchestrator passes each subagent only its one input artifact — never the whole conversation |
| 3. Eliminate hallucination | `authoritative-references` skill + a downstream QA/Auditor that check claims against sources |
| 4. Eliminate comment pollution | Implementer defaults to zero comments; Auditor flags noise and any "AI-generated" comment |
| 5. Quality code + docs | every stage emits a reviewable doc artifact alongside the code |
| 6. Respect principles | SOLID/DDD/YAGNI/TDD embedded in each agent's mandate; Auditor scores adherence |
| 7. Design deliberately | Architect produces C4, UML sequence diagrams, and ADRs at tailored depth |
| 8. Authoritative sources | allowlist skill + explicit NON-authoritative list; Architect/Auditor cite official docs |
| 9. Auditable team | the on-disk artifact contract in `docs/PIPELINE.md` makes every handoff legible |

## Install

Two paths: **remote** (`npx`, install into any project from the hosted repo) or **local** (workspace-scoped, for this repo).

### Remote install (`npx`)

Run this from anywhere — it registers the marketplace straight from the hosted git repo (no clone) and installs the plugin. Requires the `claude` CLI and Node ≥ 18.

```bash
npx git+https://github.com/hismaili-awesome-ai/software-agents-squad.git
```

It:
1. Runs `claude plugin marketplace add <repo>` against the repo root `.claude-plugin/marketplace.json`, then `claude plugin install spring-boot-team@software-factory`.
2. Defaults to **user** scope (available in every project) and asks you to confirm — press Enter to accept, type `project`/`local` to change, or `n` to cancel.
3. Prints the recommended per-project permissions and reminds you to `/reload-plugins`.

Flags: `--scope <user|project|local>`, `--ref <branch|tag>`, `--repo <git-url>`, `-y/--yes` (skip the prompt, e.g. for CI).

> **Note:** the marketplace name is `software-factory` (kit-neutral, shared by every plugin in this repo — see ADR-0001). Adding it replaces any existing marketplace already registered under that same name (Claude Code allows one marketplace per name).

### Local install (this repo only)

The kit activates **only in this repository**. It writes to project-local `.claude/settings.local.json` and touches nothing under `~/.claude`.

```bash
bash spring-boot-kit/install-local.sh
```

The script:
1. Registers the repo-root marketplace (`software-factory`): `claude plugin marketplace add .`.
2. Enables the plugin project-scoped: `"enabledPlugins": {"spring-boot-team@software-factory": true}` in `.claude/settings.local.json`.
3. Adds conservative project-local permissions (see `install-local.sh` for the exact list): scoped Maven/Gradle build/test commands (wrapper or system), container-engine probes for Testcontainers, and `WebFetch` for the authoritative domains only.

> **Container engine:** integration tests use Testcontainers, which needs a running engine — **Docker, Podman, nerdctl, or Finch**. Stage 0 (`spring-preflight`) detects which one is present, **starts it if it's installed but down** (e.g. `podman machine start`), then wires it (including the Podman socket + Ryuk env). Only a *not-installed* engine blocks integration tests.

### Manual install (if you prefer not to run the script)

```bash
claude plugin marketplace add .
```

Then add to `.claude/settings.local.json` in this repo:

```json
{
  "enabledPlugins": { "spring-boot-team@software-factory": true },
  "permissions": {
    "allow": [
      "Bash(./mvnw:*)", "Bash(mvn:*)", "Bash(./gradlew:*)", "Bash(gradle:*)",
      "Bash(command -v:*)", "Bash(docker info:*)", "Bash(podman:*)", "Bash(nerdctl:*)", "Bash(finch:*)",
      "Bash(colima:*)", "Bash(limactl:*)", "Bash(systemctl --user start podman.socket)", "Bash(open -a Docker)",
      "WebFetch(domain:docs.spring.io)", "WebFetch(domain:spring.io)",
      "WebFetch(domain:owasp.org)", "WebFetch(domain:jakarta.ee)"
    ]
  }
}
```

Restart Claude Code (or run `/plugin`) so the plugin, its agents (six pipeline roles + `spring-preflight`), and the two commands load.

## Use

- **Full pipeline:** `/spring-feature <describe the feature>` — detects the build/container environment (stage 0), runs all six roles in order, stops for your answers on architectural open questions, then routes QA/Auditor findings back to the right role via `spring-triage` (human-gating any decision) until they close. Never commits.
- **Audit only:** `/spring-audit <path or snippet>` — runs just the Auditor on existing code.

Artifacts land in the **target project** under `docs/pipeline/<feature>/`. See `docs/PIPELINE.md` for the full handoff contract.

## Validate

Work through [`TESTING.md`](./TESTING.md): four scenarios (greenfield CRUD, an architectural decision, auditing a flawed snippet, and comment-pollution cleanup), each with an exact prompt, expected artifacts, and a pass/fail checklist tied to the 9 goals.

## Uninstall

```bash
claude plugin marketplace remove software-factory
```

Then remove the `enabledPlugins` entry (and any permissions you no longer want) from `.claude/settings.local.json`.
