# Improvement backlog

Tier-2 self-improvement channel (see `docs/DESIGN.md`). Agents append proposed changes to
their own contracts here — they do **not** edit their own definitions (plugin agents don't
hot-reload). The maintainer reviews, applies, validates against `TESTING.md`, and releases.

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

## Seeded from the v1 configuration audit

### IMP-001 — Auditor is told to invoke a skill it has no tool for
- Severity: High
- Target: `plugins/spring-boot-team/agents/spring-auditor.md`
- Proposed: add `Skill` to `tools:` (or preload via `skills: [authoritative-references]`).
  Body says "Invoke the `authoritative-references` skill" but `tools:` omits `Skill`, so the
  call no-ops and the most security-critical agent loses its allowlist grounding.
- Rationale: subagents can only invoke skills through the `Skill` tool.
- Validates: Scenario 3 (audit a flawed snippet) — citations must resolve to the allowlist.
- Status: applied (added `Skill` to `spring-auditor.md` tools)
- Raised by: v1 review

### IMP-002 — Build assumptions hardcode `./mvnw` at repo root
- Severity: High
- Target: all agents + `install-local.sh` → resolved by Stage 0 preflight (`docs/DESIGN.md`)
- Proposed: introduce a preflight stage that detects build tool, build root/module, and
  test commands; agents consume `00-preflight.md`. Wrapper may live in a subdir (e.g.
  `backend/mvnw`) and Gradle projects exist.
- Rationale: generic, enterprise-grade; no target-repo coupling. Required for OSS.
- Validates: Scenarios 1–3 on both a root-level and a subdir/multi-module project.
- Status: applied (new `spring-preflight` agent writes `00-preflight.md`; Implementer/QA consume it)
- Raised by: v1 review

### IMP-003 — Container engine is assumed to be Docker
- Severity: High
- Target: Stage 0 preflight; Implementer/QA Testcontainers usage
- Proposed: probe `docker → podman → nerdctl → finch`, require the daemon/machine up, and
  emit the Testcontainers env for non-docker engines (podman socket, Ryuk disable).
- Rationale: podman-only machines (no docker) fail `./mvnw verify` today.
- Validates: Scenario 1 with podman as the only engine present.
- Status: applied (preflight probes docker→podman→nerdctl→finch and emits Testcontainers env)
- Raised by: v1 review

### IMP-004 — Permissions are exact-match, too brittle for TDD
- Severity: Medium
- Target: `install-local.sh`, `README.md`
- Proposed: replace `Bash(./mvnw test)` etc. with scoped prefixes (`Bash(./mvnw:*)`,
  `Bash(mvn:*)`, `Bash(./gradlew:*)`) seeded from preflight; keep least-privilege (no blanket).
- Rationale: `-Dtest=…` single-test loops don't match exact strings → prompts every iteration.
- Validates: Scenario 1 — implementer runs single-test loops without permission prompts.
- Status: applied (scoped prefixes in `install-local.sh` + `README.md`; container-probe perms added)
- Raised by: v1 review

### IMP-005 — Preload always-needed skills via `skills:` frontmatter
- Severity: Medium
- Target: architect / sme / implementer / auditor
- Proposed: add `skills:` preload (e.g. Implementer `skills: [spring-boot-conventions,
  spring-testing]`) so core knowledge is guaranteed present rather than hoped-invoked;
  cuts a discovery round-trip and duplicate WebFetches.
- Rationale: addresses "agents re-derive static knowledge"; provider-portable (helps local-model routing).
- Validates: Scenario 1 — conventions honored without ad-hoc skill invocation.
- Status: applied (one core skill preloaded per role: architect+auditor → authoritative-references, sme+implementer → spring-boot-conventions; rest on-demand to bound token cost)
- Raised by: v1 review

### IMP-006 — Skills referenced by bare name, not plugin-scoped id
- Severity: Low
- Target: all agent bodies
- Proposed: reference plugin skills as `spring-boot-team:<skill>` where an explicit invoke
  is intended (auto-invocation by description still works, so this is a precision nit).
- Rationale: a plugin skill's invocable id is namespaced.
- Validates: any scenario that cites a skill.
- Status: applied (agent bodies + skill cross-refs now use `spring-boot-team:<skill>`)
- Raised by: v1 review

### IMP-007 — Specifier told to cite authorities but has only WebSearch
- Severity: Low
- Target: `spring-specifier.md`
- Proposed: either add `WebFetch` + the allowlist skill, or soften the mandate to
  "flag `[ASSUMPTION]`; deep citation is the Architect's job."
- Rationale: internal inconsistency between mandate and tools.
- Validates: Scenario 2 — no unsourced claims presented as fact.
- Status: applied (mandate softened to match tools; deep citation deferred to Architect)
- Raised by: v1 review

### IMP-008 — QA and Auditor were told to write reports but had no `Write` tool
- Severity: High
- Target: `spring-qa.md`, `spring-auditor.md`
- Proposed: add `Write` to both `tools:` lists.
- Rationale: both agents' "Output: …-report.md" is impossible without `Write` (same class of
  bug as IMP-001). Surfaced while wiring them to also append to `findings.yml`.
- Validates: Scenarios 1 & 3 — the report files actually get written.
- Status: applied (added `Write` to both while building the v2 findings pipeline)
- Raised by: v2-core implementation (self-improvement backlog in action)

---

## v2 core (feedback loops) — landed

Structured findings + routing shipped: `spring-findings-protocol` skill (schema, taxonomy,
up-then-down discipline, human gate, `findings.yml` lifecycle), `spring-triage` router
(`06-remediation-plan.md`), QA/Auditor emitting structured findings, the escalation /
accept-reassign protocol in the pipeline roles, and the orchestrator remediation loop. See
`docs/DESIGN.md` for the contract. Remaining v2 work: end-to-end validation on a real feature;
the SQLite audit-trail and UI extensions (roadmap).
