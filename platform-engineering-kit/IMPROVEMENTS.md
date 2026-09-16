# Improvement backlog

Self-improvement channel (see `docs/DESIGN.md`). Agents append proposed changes to their own
contracts here — they do **not** edit their own definitions (plugin agents don't hot-reload).
The maintainer reviews, applies, validates against `TESTING.md`, and releases.

Entry format:
```
### <id> — <title>
- Severity:   Critical | High | Medium | Low
- Target:     <agent or file>
- Proposed:   <the change, ideally as a diff>
- Rationale:  <why>
- Validates:  <TESTING.md scenario that proves it>
- Status:     open | applied | rejected
- Raised by:  <agent / review / session id>
```

---

## Status at v1

Unlike `spring-boot-kit`, this kit's v1 was built **after** auditing spring-boot-kit's own
`IMPROVEMENTS.md`, so the eight fixes tracked there (Skill-tool/Write-tool consistency,
Stage-0 preflight, scoped permissions, preloaded skills, plugin-scoped skill ids) are already
incorporated in the shipped agent definitions rather than pending as backlog items — see
`docs/DESIGN.md`, "What we carried forward."

No entries are seeded here yet. The items below are the known candidates for a v1
configuration audit (same exercise spring-boot-kit ran that produced its backlog) — run it
once `TESTING.md`'s scenarios have executed end to end on a real cluster, and file findings
here.

## Filed from the v1 post-build audit

### IMP-101 — Root marketplace name was kit-specific, so local and remote refs differed
- Severity: Medium
- Target: `.claude-plugin/marketplace.json` (repo root), `docs/adr/0001-plugin-distribution.md`
- Proposed: rename the repo-root marketplace to a kit-neutral name so one catalog can serve
  every kit, and register it for local installs too, making a plugin's ref identical whether
  it is installed locally or remotely.
- Rationale: the old name (`spring-boot-kit`) was semantically wrong for a multi-kit catalog
  and produced two different refs for the same plugin. Claude Code v2.1.226 allows only one
  remotely-addable marketplace per repository (`marketplace add` has no path/subdir option),
  so per-kit remote marketplaces were not an option.
- Applied: catalog renamed to `software-factory`; per-kit `marketplace.json` files removed;
  both `install-local.sh` scripts now register the repo root; `bin/install.js` gained
  `--plugin`; ADR-0001 rewritten as a plugin-agnostic, extensible distribution decision and
  ADR-0002 added for this plugin. Refs are now `spring-boot-team@software-factory` and
  `platform-team@software-factory`, local and remote.
- Validates: local + remote install of both plugins resolve to the same ref per plugin.
- Status: applied (2026-08-08, maintainer decision)
- Raised by: v1 post-build audit

### IMP-102 — Several allowlisted authoritative sources are not machine-retrievable
- Severity: Medium
- Target: `skills/authoritative-references/SKILL.md` (documented), agent behavior (open)
- Proposed: documented in the skill's new "Retrievability" section. Verified by fetch:
  kubernetes.io / istio.io / developer.hashicorp.com are retrievable; `docs.openshift.com`
  301-redirects cross-host to `docs.redhat.com`, which returns 403 to automated fetches, as
  do cisa.gov and the NSA/CISA guidance PDF; CIS Benchmark PDFs are registration-walled.
  Remaining work: decide whether to vendor permitted excerpts into a `references/` directory
  so the Architect/Auditor have a reachable primary source for OpenShift/CIS/NSA-CISA claims.
- Rationale: an agent instructed to cite a source it cannot fetch is precisely the condition
  that produces a fabricated-but-plausible citation — the failure mode this kit exists to
  prevent. Documenting the gap is a mitigation, not a fix.
- Validates: Scenario 2 and 3 — every citation resolves, or is marked `[ASSUMPTION]`.
- Status: partially applied (documented); vendoring decision open
- Raised by: v1 post-build audit

### Known candidates for a v1 audit pass (not yet filed as findings — do so after first real run)
- Confirm every agent whose body invokes a `platform-team:<skill>` actually has `Skill` in
  its `tools:` list (the class of bug spring-boot-kit's IMP-001 caught).
- Confirm `platform-qa` and `platform-auditor` both have `Write` in `tools:` (IMP-008's
  class of bug) — verified at authoring time, worth re-confirming after any edit.
- Confirm the `install-local.sh` permission list is scoped (prefix-based, e.g.
  `Bash(terraform:*)`) rather than exact-match strings that break on flag variation — IMP-004's
  class of issue, already applied here but easy to regress on a future edit.
- Validate the `kind-*`/`k3d-*`/`minikube`/`docker-desktop`/`crc*` context-classification
  pattern list against real-world context-naming conventions (e.g. Rancher Desktop, OrbStack)
  — the pattern list may need to grow, but only ever to add unambiguously-local names, never
  to loosen the `unknown` default.

## Filed from the cross-kit comparison (2026-09-16)

### IMP-103 — Four referenced docs did not exist, one of them cited inside an agent prompt
- Severity: High
- Target: `docs/DESIGN.md`, `docs/PIPELINE.md`, `docs/LOCAL-MODELS.md`,
  `../docs/adr/0001-plugin-distribution.md`, `../docs/adr/0002-platform-team-plugin.md`
- Proposed: write them.
- Rationale: `README.md` (6 references), `install-local.sh` (2), `IMPROVEMENTS.md` (3) and
  `agents/platform-preflight.md:106` all pointed at files that were not in the repository. The
  last one is the serious case: an agent instructed to consult `docs/DESIGN.md` for the
  plugin-wide `terraform apply` rule found nothing there, so a hard safety rule rested on a
  dangling reference. For a kit whose stated purpose is eliminating unverified claims, shipping
  citations to non-existent documents is the failure mode it exists to prevent.
- Applied: all five written. Content reconstructed from what the repository already asserts
  about them — the README's safety-boundary section, IMP-101's description of ADR-0001, and the
  agent definitions themselves — not invented. `LOCAL-MODELS.md` is explicitly marked
  **roadmap, not shipped**, per the `CLAUDE.md` rule against describing planned structure as
  current state.
- Cause: `.gitignore` carried a bare `docs` entry, which git applies to **every** directory of
  that name at any depth — so the repo-root `docs/adr/` and every per-kit `docs/` were excluded
  from version control, whether or not anyone had written them. `git log` confirms no `docs/`
  path was ever tracked. The rule's real purpose is keeping the pipeline artifacts the kits
  produce (`docs/pipeline/<feature>/`) out of this repository during test runs; it was simply
  scoped too widely. Narrowed to `docs/pipeline/` and `*/docs/pipeline/`, which was verified to
  still ignore a generated artifact while tracking the repo's own documents.
- Validates: every relative link in `README.md`, `install-local.sh` and the agent bodies
  resolves to a file; `docs/pipeline/**` is still ignored.
- Status: applied (2026-09-16)
- Raised by: cross-kit comparison against `platform-eng-agents`

### IMP-104 — The documented remote install pointed at a repository this code is not in
- Severity: High
- Target: `bin/install.js:9`, `platform-engineering-kit/README.md`, `spring-boot-kit/README.md`,
  `devops-kit/README.md`
- Proposed: replace `github.ibm.com/Hicham-ISMAILI/awesome-ai-setup.git` with
  `github.com/hismaili-awesome-ai/software-agents-squad.git`.
- Rationale: the `npx` install path is the primary documented route for every kit, and it
  resolved to an internal host that does not serve this repository. It could not have worked for
  anyone.
- Applied: all four occurrences replaced.
- Validates: `npx git+<url> --plugin platform-team` reaches a real marketplace.
- Status: applied (2026-09-16)
- Raised by: cross-kit comparison against `platform-eng-agents`

### IMP-105 — "Static validation" was a list of commands, not a runnable gate
- Severity: High
- Target: `plugins/platform-team/validators/`, and the Preflight, Implementer, QA and Auditor
  contracts
- Proposed: ship the validators and have the four roles run them.
- Rationale: the kit shipped **zero executable checks**. Every deterministic step was prose
  telling the model to run commands out of a markdown table the model itself had written at
  preflight, so the same change could get a different verdict on two runs, and a failure came
  back as a paraphrase rather than the tool's own error. Goal #2 (optimize context) also
  suffered: without a gate returning one line per target, a role that wants to know whether
  something renders has to read rendered YAML.
- Applied: `render-gate.sh` plus `yaml`, `schema`, `kustomize`, `helm`, `terraform` and `shell`
  validators, ported from `platform-eng-agents`. Preflight records a baseline and its SKIPs,
  the Implementer runs it before reporting, QA runs it as Tier 1, the Auditor runs it once
  before reading anything. Permission entries added to both install paths.
  Three properties matter and are load-bearing: a check that could not run reports **SKIP,
  never PASS**; `kubeconform`'s `-ignore-missing-schemas` is read back per-resource so an
  unschema'd CRD cannot pass silently; and `--changed` narrows only file-scoped validators,
  because a changed base breaks overlays outside the diff.
- Validates: TESTING.md Scenario 1 — the QA report's static-validation section now quotes a
  gate summary line rather than asserting tools were run.
- Status: applied (2026-09-16)
- Raised by: cross-kit comparison against `platform-eng-agents`

### IMP-106 — The Auditor had no reasons *not* to raise a finding
- Severity: Medium
- Target: `plugins/platform-team/audit-lenses/`, `agents/platform-auditor.md`
- Proposed: ship technology-scoped lenses, loaded on demand, and a false-positive discipline
  section.
- Rationale: the Auditor's mandate was a comprehensive list of things to check and nothing about
  when a thing that looks wrong is correct. Against any real repository that produces the same
  generic output — missing NetworkPolicy, missing resource limits, floating tag — including
  where the repository's own convention makes the pattern deliberate. A report the team has to
  argue down trains reviewers to skim it, and the finding that mattered goes with the rest.
- Applied: 16 lenses across `core`, `argocd`, `kubernetes`, `kustomize`, `helm`, `openshift`,
  `terraform` and `istio`, each carrying its exceptions (a DaemonSet collector is intentionally
  unpinned; a base default every overlay patches is the sanctioned pattern; sync waves do not
  order across generators; an `AuthorizationPolicy` with an empty spec is a default-deny, not a
  no-op). The Auditor now loads only the lenses its scope touches and downgrades an unverifiable
  suspicion to an observation rather than a Critical.
- Validates: TESTING.md Scenario 3 — a deliberately flawed manifest set should produce findings
  that are all real, with the documented-deliberate patterns left alone.
- Status: applied (2026-09-16)
- Raised by: cross-kit comparison against `platform-eng-agents`

### IMP-107 — `frontend-kit` never migrated to ADR-0001, and three kits still have dangling docs
- Severity: Medium
- Target: `frontend-kit/.claude-plugin/marketplace.json`, root `.claude-plugin/marketplace.json`,
  `spring-boot-kit/docs/`, `devops-kit/docs/`, `frontend-kit/docs/`
- Proposed: migrate `frontend-kit` to the `software-factory` catalog (remove its per-kit
  marketplace, add a root entry), and write the `docs/DESIGN.md` each remaining kit's README
  references.
- Rationale: ADR-0001 says per-kit marketplaces were removed, but `frontend-kit` still has one
  and has no entry in the root catalog — so it is installable neither way the ADR describes.
  Separately, `spring-boot-kit`, `devops-kit` and `frontend-kit` each reference their own
  `docs/DESIGN.md`, `docs/PIPELINE.md` and `docs/LOCAL-MODELS.md`, none of which exist — the
  same defect IMP-103 fixed for this kit only. (`docs/_workspace-profile.md` and
  `docs/03-benchmark.md` are **not** part of this: those are artifacts the pipelines produce in
  the target project, not documents that belong to this repository.)
- Validates: every kit README's relative links resolve; every plugin installs by the same ref
  shape local and remote.
- Status: open — out of scope for the change that filed it, which was scoped to this kit
- Raised by: cross-kit comparison against `platform-eng-agents`
