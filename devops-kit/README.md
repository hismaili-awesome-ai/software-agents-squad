# devops-kit

A self-contained, workspace-scoped Claude Code plugin that makes the `awesome-ai-setup`
vision **executable and testable** for the software delivery pipeline: **CI/CD, containerization,
release/deployment orchestration, observability instrumentation, and incident response.**

Instead of one generalist chat, it ships a **pipeline of eight narrow, accountable agents** —
Preflight → Specifier → Architect → SME → Implementer → QA → Auditor, with a Triage router for
feedback — each on the cheapest sufficient Claude tier, grounded in authoritative sources
(GitHub Actions/GitLab CI docs, SLSA, sigstore/cosign, the CIS Docker Benchmark, OWASP CI/CD
Security Top 10, the Google SRE Book), communicating only through named artifacts on disk. It
mirrors [`platform-engineering-kit`](../platform-engineering-kit)'s proven shape (see
`docs/DESIGN.md`) and adds the guardrail this domain needs: no agent ever publishes an
artifact to a real registry or triggers a real deploy.

## What's in the box

```
devops-kit/
  README.md                     # this file
  TESTING.md                    # validation scenarios: prompt → expected result → checklist
  IMPROVEMENTS.md               # self-improvement backlog (contract-change proposals)
  install-local.sh              # registers the marketplace + enables the plugin in THIS repo only
  docs/
    PIPELINE.md                 # the artifact handoff contract between roles
    DESIGN.md                   # design rationale, scope decisions, safety-boundary reasoning
    LOCAL-MODELS.md             # how to route cheap/deterministic roles to Ollama/MLX later
  plugins/devops-team/
    .claude-plugin/plugin.json
    agents/    devops-preflight (stage 0) + devops-{specifier,architect,sme,implementer,qa,auditor}.md + devops-triage (router)
    skills/    ci-cd-conventions, containerization-conventions, release-strategies,
               observability-conventions, incident-response-conventions, devops-security,
               devops-testing, authoritative-references, devops-findings-protocol
    commands/  devops-feature.md (full pipeline), devops-audit.md (auditor only)
```

## The eight agents

| Agent | Model / effort | Input → Output |
|---|---|---|
| `devops-preflight` (stage 0) | sonnet / low | target repo → `00-preflight.md` (CI platform, build/container tooling, registry, deploy trigger, observability stack, and the **environment safety classification**) |
| `devops-specifier` | sonnet / medium | request → `01-spec.md` (scope, actors, pipeline stages in scope, `FR-*`, acceptance criteria, `NFR-*`, out-of-scope) |
| `devops-architect` | opus / high | spec → `02-architecture.md` (C4 + HLD/LLD), `adr/ADR-*.md`, `02-open-questions.md` |
| `devops-sme` | sonnet / medium | architecture → `03-tech-spec.md` (concrete CI jobs, Dockerfiles, promotion gates, alert rules, exact paths, validation plan) |
| `devops-implementer` | sonnet / medium | tech-spec → workflow files/Dockerfiles/release scripts/alert configs (validation-first; **never publishes an image or triggers a deploy**) |
| `devops-qa` | sonnet / medium | artifacts → `04-qa-report.md` (static linting, local sandbox dry-run, registry/publish plan, gated live sandbox verification against a safe target only) |
| `devops-auditor` | opus / high | artifacts → `05-audit-report.md` (OWASP CI/CD-Security-Top-10/SLSA/CIS-Docker-Benchmark-cited findings) |
| `devops-triage` (router) | sonnet / low | `findings.yml` → `06-remediation-plan.md` (routes each finding to its owner; separates human-decision and `requires_deploy` items) |

**Model rationale (cost-aware, principle #1):** opus is reserved for the two hardest
reasoning roles — design (including the release-strategy and platform-team-boundary scope
calls) and security audit. Sonnet handles structured transformation and verification.
`docs/LOCAL-MODELS.md` documents haiku and local Ollama/MLX as swap targets for the
mechanical, deterministic steps.

## The safety boundary — read this before running the pipeline

Delivery-pipeline work can publish an artifact a real audience pulls, or trigger a deploy real
users see, in a way a local build never could. The kit encodes two distinct, non-negotiable
rules, mirroring `platform-engineering-kit`'s `terraform apply`/cluster-context boundary for
this domain:

1. **No agent ever publishes an image/artifact to a real, non-ephemeral registry, or enables/
   triggers a real deploy to a non-ephemeral environment.** Pipeline stages stop at a reviewed
   publish/deploy plan (what *would* be pushed or deployed). Actually running it is always a
   decision the human makes and executes themselves, outside the pipeline.
2. **No agent runs live sandbox verification against an environment `00-preflight.md`
   classifies `unknown`.** Live verification only runs against a target explicitly classified
   `ephemeral-sandbox` (a confirmed-teardown preview environment, a `sandbox`/`ci-test`
   environment, or a local `act` run). Every unclassifiable target defaults to unsafe — see
   `docs/DESIGN.md` for why the default is asymmetric.

## How it maps to the workspace's 9 goals

| Goal | How the kit delivers it |
|---|---|
| 1. Manage cost | opus only for Architect + Auditor; sonnet elsewhere; local-model swap doc for the rest |
| 2. Optimize context | orchestrator passes each subagent only its one input artifact — never the whole conversation |
| 3. Eliminate hallucination | `authoritative-references` skill + a downstream QA/Auditor that check claims against sources |
| 4. Eliminate comment pollution | Implementer defaults to zero comments in workflow YAML/Dockerfiles; Auditor flags noise and any "AI-generated" comment |
| 5. Quality code + docs | every stage emits a reviewable doc artifact alongside the artifacts |
| 6. Respect principles | least-privilege, immutability, defense-in-depth, DRY/YAGNI embedded in each agent's mandate; Auditor scores adherence |
| 7. Design deliberately | Architect produces C4, sequence diagrams, and ADRs at tailored depth |
| 8. Authoritative sources | allowlist skill (GitHub Actions/GitLab CI/Docker/SLSA/sigstore/CIS/OWASP/SRE) + explicit NON-authoritative list |
| 9. Auditable team | the on-disk artifact contract in `docs/PIPELINE.md` makes every handoff — and every mutation decision — legible |

## Install

Two paths: **remote** (`npx`, install into any project from the hosted repo) or **local**
(workspace-scoped, for this repo).

### Remote install (`npx`)

Run this from anywhere — it registers the marketplace straight from the hosted git repo (no
clone) and installs the plugin. Requires the `claude` CLI and Node ≥ 18.

```bash
npx git+https://github.com/hismaili-awesome-ai/software-agents-squad.git --plugin devops-team
```

It:
1. Runs `claude plugin marketplace add <repo>` against the repo root
   `.claude-plugin/marketplace.json`, then `claude plugin install devops-team@software-factory`.
2. Defaults to **user** scope (available in every project) and asks you to confirm.
3. Prints the recommended per-project permissions and reminds you to `/reload-plugins`.

Flags: `--plugin <spring-boot-team|platform-team|devops-team>` (default `spring-boot-team`),
`--scope <user|project|local>`, `--ref <branch|tag>`, `--repo <git-url>`, `-y/--yes`.

> **Note:** the marketplace is `software-factory` — kit-neutral and shared by every plugin
> in this repo, so the ref is `devops-team@software-factory` whether you install locally or
> remotely ([ADR-0001](../docs/adr/0001-plugin-distribution.md)). Claude Code allows one
> marketplace per name, and both installers register that same one.

### Local install (this repo only)

The kit activates **only in this repository**. It writes to project-local
`.claude/settings.local.json` and touches nothing under `~/.claude`.

```bash
bash devops-kit/install-local.sh
```

The script:
1. Registers the repo-root marketplace (`software-factory`): `claude plugin marketplace add .`.
2. Enables the plugin project-scoped:
   `"enabledPlugins": {"devops-team@software-factory": true}`.
3. Adds conservative project-local permissions: read-only/static CLI probes (`actionlint`,
   `yamllint`, `hadolint`, `act -n`, `docker build`, `docker inspect`, `cosign verify`), and
   `WebFetch` for the authoritative domains only. It does **not** add blanket permission for
   `docker push` or any real deploy CLI — those remain subject to per-call approval, on top of
   the agent-level guardrails above.

### Manual install (if you prefer not to run the script)

```bash
claude plugin marketplace add .
```

Then add to `.claude/settings.local.json` in this repo:

```json
{
  "enabledPlugins": { "devops-team@software-factory": true },
  "permissions": {
    "allow": [
      "Bash(command -v:*)",
      "Bash(actionlint:*)", "Bash(yamllint:*)", "Bash(hadolint:*)",
      "Bash(act -n:*)", "Bash(docker build:*)", "Bash(docker inspect:*)",
      "Bash(docker manifest:*)", "Bash(cosign verify:*)",
      "Bash(gh run:*)", "Bash(gh workflow list:*)",
      "WebFetch(domain:docs.github.com)", "WebFetch(domain:docs.gitlab.com)",
      "WebFetch(domain:docs.docker.com)", "WebFetch(domain:slsa.dev)",
      "WebFetch(domain:docs.sigstore.dev)", "WebFetch(domain:opentelemetry.io)",
      "WebFetch(domain:prometheus.io)", "WebFetch(domain:sre.google)",
      "WebFetch(domain:argo-rollouts.readthedocs.io)", "WebFetch(domain:docs.flagger.app)",
      "WebFetch(domain:cisecurity.org)", "WebFetch(domain:owasp.org)"
    ]
  }
}
```

Restart Claude Code (or run `/plugin`) so the plugin, its eight agents (six pipeline roles +
`devops-preflight` + `devops-triage`), and the two commands load.

## Use

- **Full pipeline:** `/devops-feature <describe the feature>` — detects the toolchain and
  environment-safety classification (stage 0), runs all roles in order, stops for your answers
  on architectural open questions, then routes QA/Auditor findings back to the right role via
  `devops-triage` (human-gating any decision or anything requiring a real publish/deploy)
  until they close. Never commits, never publishes, never deploys, never mutates an
  unclassified environment.
- **Audit only:** `/devops-audit <path>` — runs just the Auditor on existing artifacts.

Artifacts land in the **target project** under `docs/pipeline/<feature>/`. See
`docs/PIPELINE.md` for the full handoff contract and `docs/DESIGN.md` for the safety-boundary
reasoning, including this kit's explicit boundary with `platform-team` (this kit stops at the
artifact and the CI job; Kubernetes/Terraform manifest authorship is `platform-team`'s job).

## Validate

Work through [`TESTING.md`](./TESTING.md): scenarios covering a greenfield CI/CD pipeline, an
architectural decision (release-strategy choice), auditing a flawed workflow/Dockerfile, and
the real-publish/real-deploy / unknown-environment safety gates specifically.

## Uninstall

```bash
claude plugin marketplace remove software-factory
```

Then remove the `enabledPlugins` entry (and any permissions you no longer want) from
`.claude/settings.local.json`.
