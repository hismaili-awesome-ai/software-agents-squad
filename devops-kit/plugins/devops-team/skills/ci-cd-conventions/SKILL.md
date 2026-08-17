---
name: ci-cd-conventions
description: Use when structuring, reviewing, or specifying CI/CD pipelines (GitHub Actions, GitLab CI, Jenkins). Encodes job structure, permission scoping, caching, and required-check idioms the whole team must follow, regardless of platform.
---

# CI/CD conventions

Authoritative baseline for how a CI/CD pipeline is structured in this workspace. Cite
`docs.github.com`/`docs.gitlab.com` when a downstream artifact needs a source (see
`devops-team:authoritative-references`).

## Job structure

- Order stages cheapest-and-fastest-fail-first: lint → unit test → build → scan → integration
  test → package → publish → deploy-trigger. A pipeline that runs an expensive integration
  suite before a `yamllint`/type-check wastes compute on commits that were never going to pass.
- Split independent work into parallel jobs (matrix builds, fan-out per package/service) rather
  than one monolithic job — faster feedback, and a failure localizes to the job that caused it.
- Every job that can be cached should be: dependency caches keyed on the lockfile hash, build
  caches keyed on a content hash of the inputs, not on a branch name or `latest`.
- Name jobs and required-status checks so a reviewer can tell what failed without opening logs
  (`lint`, `test-unit`, `build-image`, `scan-image`, not `job1`/`ci`).

## Permission scoping (least privilege)

- Set an explicit `permissions:` block on every workflow/job; never rely on the platform's
  default (which has historically been broad — e.g. GitHub Actions' classic default of
  `read/write` on all scopes). Grant only what the job's steps actually use
  (`contents: read`, `packages: write` only on the publish job, never blanket `write-all`).
- Prefer short-lived, OIDC-federated credentials (GitHub's `id-token: write` → cloud-provider
  role assumption, GitLab's `id_tokens:`) over long-lived secrets stored in the platform's
  secret store. Where OIDC federation is available for the target (cloud provider, registry),
  it is the default; a long-lived secret needs a stated reason.
- Workflows triggered by a fork's pull request never receive secret access
  (`pull_request`, not `pull_request_target`, unless the job that needs elevated access is
  gated behind a maintainer-approval step) — this is the single most common CI supply-chain
  mistake (see `devops-team:devops-security`).

## Reusability

- Factor a step sequence used by more than one workflow into a reusable workflow
  (`workflow_call` on GitHub Actions) or a composite action / GitLab CI `include:` template,
  rather than copy-pasting the same steps into every pipeline file.
- Pin any third-party action or template to an immutable reference — a commit SHA, not a
  mutable tag like `@v3` — per `devops-team:devops-security`.

## Triggers and required checks

- Scope `on:`/`rules:` conditions precisely: a build-and-test job runs on every push/PR; a
  publish/deploy-trigger job runs only on the branches/tags the release strategy names
  (`devops-team:release-strategies`), never on every push.
- Where the platform supports it, register the pipeline's key jobs as required status checks
  on the protected branch so a failing pipeline blocks merge — state this as a design
  requirement even though enabling it is a repo-settings action outside what this pipeline
  writes as a file.

## Secrets in logs

- Never `echo`, `print`, or otherwise write a secret value to stdout/stderr; most platforms
  mask known secret values automatically, but a value derived from a secret (e.g. a
  base64-decoded form) is not automatically masked — treat any transformation of a secret as
  itself secret.

## Checklist
- [ ] Stages ordered cheapest/fastest-fail-first.
- [ ] Every workflow/job has an explicit, minimal `permissions:` block.
- [ ] No long-lived secret used where OIDC federation is available.
- [ ] Fork-triggered PR workflows have no secret access.
- [ ] Third-party actions/templates pinned to a commit SHA, not a mutable tag.
- [ ] Publish/deploy-trigger jobs are scoped to the branches/tags the release strategy names.
