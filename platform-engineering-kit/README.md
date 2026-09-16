# platform-engineering-kit

A self-contained, workspace-scoped Claude Code plugin that makes the `awesome-ai-setup`
vision **executable and testable** for cloud-native platform engineering: **Kubernetes,
OpenShift, Istio/service mesh, Terraform/cloud IaC, and GitOps delivery (ArgoCD/Flux)**.

Instead of one generalist chat, it ships a **pipeline of eight narrow, accountable agents** —
Preflight → Specifier → Architect → SME → Implementer → QA → Auditor, with a Triage router for
feedback — each on the cheapest sufficient Claude tier, grounded in authoritative sources
(Kubernetes/Istio/OpenShift/Terraform docs, CIS Benchmarks, NSA/CISA guidance), communicating
only through named artifacts on disk. It carries forward the lessons learned building
[`spring-boot-kit`](../spring-boot-kit) (see `docs/DESIGN.md`) and adds the guardrails this
domain needs that application code doesn't: a cluster-context safety classification, and a
hard rule that no agent ever runs `terraform apply`.

## What's in the box

```
platform-engineering-kit/
  README.md                     # this file
  TESTING.md                    # validation scenarios: prompt → expected result → checklist
  IMPROVEMENTS.md               # self-improvement backlog (contract-change proposals)
  install-local.sh              # registers the marketplace + enables the plugin in THIS repo only
  docs/
    PIPELINE.md                 # the artifact handoff contract between roles
    DESIGN.md                   # design rationale, scope decisions, safety-boundary reasoning
    LOCAL-MODELS.md             # how to route cheap/deterministic roles to Ollama/MLX later
  plugins/platform-team/
    .claude-plugin/plugin.json
    agents/    platform-preflight (stage 0) + platform-{specifier,architect,sme,implementer,qa,auditor}.md + platform-triage (router)
    skills/    kubernetes-conventions, openshift-conventions, istio-service-mesh,
               terraform-iac-conventions, gitops-conventions, platform-security,
               platform-testing, authoritative-references, platform-findings-protocol
    commands/  platform-feature.md (full pipeline), platform-audit.md (auditor only)
    validators/    deterministic render gate — scripts, never model work
    audit-lenses/  the judgement a schema cannot express, loaded on demand
```

## The eight agents

| Agent | Model / effort | Input → Output |
|---|---|---|
| `platform-preflight` (stage 0) | sonnet / low | target repo + cluster → `00-preflight.md` (CLI, packaging convention, mesh, GitOps tool, and the cluster **context safety classification**) |
| `platform-specifier` | sonnet / medium | request → `01-spec.md` (scope, actors, target environment, `FR-*`, acceptance criteria, `NFR-*`, out-of-scope) |
| `platform-architect` | opus / high | spec → `02-architecture.md` (C4 + HLD/LLD), `adr/ADR-*.md`, `02-open-questions.md` |
| `platform-sme` | sonnet / medium | architecture → `03-tech-spec.md` (concrete K8s/OpenShift/Istio/Terraform/GitOps resources, exact paths, validation plan) |
| `platform-implementer` | sonnet / medium | tech-spec → manifests/charts/Terraform/GitOps artifacts (validation-first; **never applies to a cluster or cloud account**) |
| `platform-qa` | sonnet / medium | artifacts → `04-qa-report.md` (static validation, plan-only Terraform check, dry-run, gated live verification against a safe context only) |
| `platform-auditor` | opus / high | artifacts → `05-audit-report.md` (CIS/NSA-CISA-cited security + design findings) |
| `platform-triage` (router) | sonnet / low | `findings.yml` → `06-remediation-plan.md` (routes each finding to its owner; separates human-decision and `requires_apply` items) |

**Model rationale (cost-aware, principle #1):** opus is reserved for the two hardest
reasoning roles — design (including the provisioning-vs-workload and multi-tenancy scope
calls) and security audit. Sonnet handles structured transformation and verification.
`docs/LOCAL-MODELS.md` documents haiku and local Ollama/MLX as swap targets for the
mechanical, deterministic steps.

## The safety boundary — read this before running the pipeline

Platform-engineering work can mutate shared, expensive, or hard-to-reverse infrastructure in a
way Spring Boot's `mvnw test` never could. The kit encodes two distinct, non-negotiable rules:

1. **No agent ever runs `terraform apply` or `terraform destroy`.** IaC stages stop at
   `terraform plan` (read-only). Provisioning or destroying real cloud infrastructure is
   always a decision the human makes and executes themselves, outside the pipeline.
2. **No agent applies or deletes against a Kubernetes/OpenShift context `00-preflight.md`
   classifies `unknown`.** Live verification (rollout status, mesh analysis, policy checks)
   only runs against a context matching a `kind-*`/`k3d-*`/`minikube`/`docker-desktop`/`crc*`
   name pattern (`local-ephemeral`), or a throwaway cluster QA creates and tears down itself.
   Every unclassifiable context defaults to unsafe — see `docs/DESIGN.md` for why the default
   is asymmetric.

## The render gate — deterministic checks are scripts, never model work

`validators/render-gate.sh` composes the per-technology validators the repository actually needs.
Preflight runs it once to record a baseline, the Implementer runs it before reporting, QA runs it
as Tier 1, and the Auditor runs it before reading a single manifest.

| Validator | Checks | Degrades to |
|---|---|---|
| `yaml.sh` | syntax, duplicate keys | Python parse when `yamllint` is absent |
| `schema.sh` | manifests against component schemas (`kubeconform` + CRD catalog) | structural check, reported as SKIP |
| `kustomize.sh` | every overlay builds | `oc` / `kubectl kustomize` |
| `helm.sh` | `ci/*-values.yaml` renders, else `helm lint` | — |
| `terraform.sh` | `fmt -check`, and `validate` where already initialized | SKIP — it never runs `init` for you |
| `shell.sh` | `bash -n` + `shellcheck` | syntax only |

```bash
validators/render-gate.sh                          # whole repo, auto-detect
validators/render-gate.sh deploy/kustomize         # scope to a subtree
validators/render-gate.sh --only yaml,kustomize .  # pick validators explicitly
validators/render-gate.sh --changed main           # only what the branch touched
```

**A check that cannot run reports SKIP, never PASS.** A missing binary must not silently become a
green build, so the gate names what it did not verify — including, one level down, every CRD kind
`kubeconform` had no schema for. A file whose only resources were unverified gets no PASS at all.

**`--changed` narrows only what it safely can.** File-scoped checks (`yaml`, `schema`, `shell`)
judge each file alone, so restricting them to the diff loses nothing. Build-scoped checks
(`kustomize`, `helm`, `terraform`) do not have that property — one changed base breaks overlays
nowhere near the diff — so they run over the whole scope regardless. A git ref the gate cannot
resolve exits `2`; it never reports "no changes" for a ref that does not exist.

## Audit lenses — and the reasons *not* to raise a finding

`audit-lenses/<technology>/` carries what a schema cannot express. The Auditor loads **only the
lenses its scope touches**, and never a lens for a technology the repository does not use.

```
audit-lenses/
  core/         secrets.md  substitution.md              (always)
  argocd/       applications.md  appproject-tenancy.md  sync-ordering.md
  kubernetes/   node-placement.md  namespaces.md  workload-hygiene.md  rbac.md  pod-security.md
  kustomize/    overlays.md
  helm/         chart-hygiene.md
  openshift/    olm.md
  terraform/    state-and-providers.md  blast-radius.md
  istio/        mtls-and-authz.md
```

Half of what a lens is for is stating when *not* to flag something — an auditor that reports
noise trains reviewers to skim, and the finding that mattered goes with the rest:

> **DaemonSet exception.** Collectors and agents that must run on every node (log collectors,
> node exporters, OTel collectors in daemonset mode) are intentionally **not** pinned. Never flag
> these as missing placement. — `kubernetes/node-placement.md`

> An `AuthorizationPolicy` with an empty `spec: {}` **denies everything in its scope**. It reads
> like a no-op and behaves like a default-deny. — `istio/mtls-and-authz.md`

> Removing an element from a `count` list shifts every index after it, so one deletion replaces
> every subsequent resource. `for_each` keyed by a stable identifier does not. —
> `terraform/blast-radius.md`

## How it maps to the workspace's 9 goals

| Goal | How the kit delivers it |
|---|---|
| 1. Manage cost | opus only for Architect + Auditor; sonnet elsewhere; local-model swap doc for the rest |
| 2. Optimize context | orchestrator passes each subagent only its one input artifact — never the whole conversation |
| 3. Eliminate hallucination | `authoritative-references` skill + a downstream QA/Auditor that check claims against sources |
| 4. Eliminate comment pollution | Implementer defaults to zero comments in YAML/HCL; Auditor flags noise and any "AI-generated" comment |
| 5. Quality code + docs | every stage emits a reviewable doc artifact alongside the artifacts |
| 6. Respect principles | least-privilege, defense-in-depth, immutability, declarative-GitOps, DRY/YAGNI embedded in each agent's mandate; Auditor scores adherence |
| 7. Design deliberately | Architect produces C4, sequence diagrams, and ADRs at tailored depth |
| 8. Authoritative sources | allowlist skill (K8s/Istio/OpenShift/Terraform docs, CIS, NSA/CISA) + explicit NON-authoritative list |
| 9. Auditable team | the on-disk artifact contract in `docs/PIPELINE.md` makes every handoff — and every mutation decision — legible |

## Install

Two paths: **remote** (`npx`, install into any project from the hosted repo) or **local**
(workspace-scoped, for this repo).

### Remote install (`npx`)

Run this from anywhere — it registers the marketplace straight from the hosted git repo (no
clone) and installs the plugin. Requires the `claude` CLI and Node ≥ 18.

```bash
npx git+https://github.com/hismaili-awesome-ai/software-agents-squad.git --plugin platform-team
```

It:
1. Runs `claude plugin marketplace add <repo>` against the repo root
   `.claude-plugin/marketplace.json`, then `claude plugin install platform-team@software-factory`.
2. Defaults to **user** scope (available in every project) and asks you to confirm.
3. Prints the recommended per-project permissions and reminds you to `/reload-plugins`.

Flags: `--plugin <spring-boot-team|platform-team>` (default `spring-boot-team`),
`--scope <user|project|local>`, `--ref <branch|tag>`, `--repo <git-url>`, `-y/--yes`.

> **Note:** the marketplace is `software-factory` — kit-neutral and shared by every plugin
> in this repo, so the ref is `platform-team@software-factory` whether you install locally
> or remotely ([ADR-0001](../docs/adr/0001-plugin-distribution.md)). Claude Code allows one
> marketplace per name, and both installers register that same one.

### Local install (this repo only)

The kit activates **only in this repository**. It writes to project-local
`.claude/settings.local.json` and touches nothing under `~/.claude`.

```bash
bash platform-engineering-kit/install-local.sh
```

The script:
1. Registers the repo-root marketplace (`software-factory`): `claude plugin marketplace add .`.
2. Enables the plugin project-scoped:
   `"enabledPlugins": {"platform-team@software-factory": true}`.
3. Adds conservative project-local permissions: read-only/static CLI probes (`kubectl
   api-resources`, `helm lint`, `kustomize build`, `terraform validate`/`plan`, `conftest`,
   `kubeconform`), and `WebFetch` for the authoritative domains only. It does **not** add
   blanket permission for `kubectl apply`/`helm install`/`terraform apply` — those remain
   subject to per-call approval, on top of the agent-level guardrails above.

### Manual install (if you prefer not to run the script)

```bash
claude plugin marketplace add .
```

Then add to `.claude/settings.local.json` in this repo:

```json
{
  "enabledPlugins": { "platform-team@software-factory": true },
  "permissions": {
    "allow": [
      "Bash(command -v:*)",
      "Bash(:*render-gate.sh:*)", "Bash(:*validators/:*)",
      "Bash(kubectl api-resources:*)", "Bash(kubectl config current-context)",
      "Bash(kubectl cluster-info:*)", "Bash(kubectl get ns:*)",
      "Bash(oc version:*)",
      "Bash(helm lint:*)", "Bash(helm template:*)",
      "Bash(kustomize build:*)",
      "Bash(terraform:*)",
      "Bash(conftest test:*)", "Bash(kubeconform:*)", "Bash(kubeval:*)",
      "Bash(kube-score:*)", "Bash(istioctl:*)",
      "WebFetch(domain:kubernetes.io)", "WebFetch(domain:istio.io)",
      "WebFetch(domain:docs.redhat.com)", "WebFetch(domain:docs.openshift.com)",
      "WebFetch(domain:developer.hashicorp.com)",
      "WebFetch(domain:registry.terraform.io)", "WebFetch(domain:argo-cd.readthedocs.io)",
      "WebFetch(domain:fluxcd.io)", "WebFetch(domain:cisecurity.org)",
      "WebFetch(domain:openpolicyagent.org)"
    ]
  }
}
```

Restart Claude Code (or run `/plugin`) so the plugin, its eight agents (six pipeline roles +
`platform-preflight` + `platform-triage`), and the two commands load.

## Use

- **Full pipeline:** `/platform-feature <describe the feature>` — detects the toolchain and
  cluster-safety classification (stage 0), runs all roles in order, stops for your answers on
  architectural open questions, then routes QA/Auditor findings back to the right role via
  `platform-triage` (human-gating any decision or anything requiring `terraform apply`) until
  they close. Never commits, never applies infrastructure, never mutates an unclassified
  cluster.
- **Audit only:** `/platform-audit <path>` — runs just the Auditor on existing artifacts.

Artifacts land in the **target project** under `docs/pipeline/<feature>/`. See
`docs/PIPELINE.md` for the full handoff contract and `docs/DESIGN.md` for the safety-boundary
reasoning.

## Validate

Work through [`TESTING.md`](./TESTING.md): scenarios covering a greenfield Kubernetes
deployment, an architectural decision (mTLS/multi-tenancy), auditing a flawed manifest set,
and the Terraform-apply / unknown-context safety gates specifically.

## Uninstall

```bash
claude plugin marketplace remove software-factory
```

Then remove the `enabledPlugins` entry (and any permissions you no longer want) from
`.claude/settings.local.json`.
