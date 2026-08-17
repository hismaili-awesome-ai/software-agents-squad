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
