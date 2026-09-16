# ADR-0002: `platform-team` ships as its own plugin, not as a mode of `spring-boot-team`

- **Status:** Accepted
- **Date:** 2026-08-08

## Context

`spring-boot-kit` established the agent-team pipeline shape: Specifier → Architect → SME →
Implementer → QA → Auditor, artifacts on disk, cost-aware model routing. Cloud-native platform
work needs the same shape, which raised the question of whether it should be a second mode of the
existing plugin or a plugin of its own.

The domains differ in ways that reach the agent contracts, not just the prompts:

- **There is no single toolchain.** A repository may use `kubectl` or `oc`, Helm, Kustomize, raw
  manifests, or Terraform, with or without a mesh or a GitOps controller. Spring Boot has
  `mvnw`.
- **"Verifying" can mutate shared infrastructure.** A Spring Boot test suite runs locally and
  costs nothing. A platform verification step can touch a shared cluster or provision billable
  cloud resources.

Both differences demand machinery the application kit has no use for: a Stage 0 preflight that
detects the toolchain and classifies cluster safety, and a hard prohibition on
`terraform apply`/`destroy` that has to bind every role.

## Options considered

1. **A mode inside `spring-boot-team`.** One plugin to install, but every agent body would carry
   branching for a domain most invocations do not use, and the safety rules would sit in prompts
   that application work loads for no reason. Rejected.
2. **A shared "core pipeline" plugin plus thin domain plugins.** The right end state if a third
   and fourth kit confirm the shape. Rejected as premature: two data points do not establish the
   abstraction, and YAGNI is a workspace principle.
3. **A separate `platform-team` plugin in the same catalog.** Chosen.

## Decision

`platform-team` ships as its own plugin under `platform-engineering-kit/`, registered in the
`software-factory` catalog per [ADR-0001](./0001-plugin-distribution.md). It reuses the pipeline
*shape* by convention rather than by shared code, and adds what the domain requires:

- `platform-preflight` as Stage 0 — toolchain detection and the cluster-context safety
  classification
- the plugin-wide rule that no agent runs `terraform apply` or `terraform destroy`
- `platform-triage` as an explicit feedback router over `findings.yml`

## Consequences

- Duplication between kits is accepted for now: the role structure and parts of the findings
  protocol are re-stated per kit rather than shared. That is the cost of not abstracting early.
- Installing both plugins means two agent sets loaded; the role names are prefixed (`platform-*`
  vs `spring-*`) so they do not collide.
- When a third kit repeats the same shape, revisit option 2.
