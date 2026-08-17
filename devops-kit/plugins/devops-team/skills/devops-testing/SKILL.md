---
name: devops-testing
description: Use when writing or reviewing validation for CI/CD, containerization, or release artifacts, or when following the validation-first workflow for pipeline-as-code. Covers static linting (actionlint/yamllint/hadolint), local sandbox dry-runs, registry/publish planning, and the ephemeral-sandbox live-verification workflow QA uses.
---

# DevOps testing (pipeline validation and live verification)

The pipeline-as-code analog of TDD: write or identify the check that encodes a requirement
before — or alongside — the workflow/Dockerfile change that must satisfy it, so a regression is
caught mechanically rather than by re-reading YAML.

## Tier 1 — static linting

Confirms a workflow file or Dockerfile is *structurally* valid and free of common mistakes,
before asking whether it's a *good* pipeline.

```bash
actionlint .github/workflows/*.yml       # GitHub Actions syntax + common-mistake linter
yamllint .gitlab-ci.yml                  # generic YAML correctness for GitLab CI/other platforms
hadolint Dockerfile                      # Dockerfile best-practice linter
```

`actionlint` catches expression-syntax errors, unreachable job dependencies, and
shellcheck-detectable issues inside `run:` steps. `hadolint` flags conventions like an
unpinned base image or a missing `USER` instruction — cross-check its findings against
`devops-team:containerization-conventions`.

## Tier 2 — local sandbox dry-run

Runs the pipeline (or the parts of it that can run offline) against synthetic inputs, without
contacting any real remote.

```bash
act -n                                    # GitHub Actions: dry-run, lists the job/step graph
act push -j build                         # actually executes the named job locally, in a container
docker build -t <feature>-local .         # local image build only — never `docker push`
```

Record the job graph and step outcomes. Confirm no step reads a secret from a plaintext
fixture — a sandbox run should use synthetic/dummy secret values, never a real credential.

## Tier 3 — registry/publish plan (read-only)

Resolve what a publish step *would* push without actually pushing:

```bash
docker inspect <feature>-local --format '{{.Id}}'   # the digest a push would produce
```

Report the target registry, image reference, and resolved tag/digest. **Never run `docker
push` or call a registry-write API in this tier** — this mirrors `terraform plan`'s
read-only guarantee in `platform-team`'s pipeline.

## Tier 4 — live sandbox verification (ephemeral only)

The only tier that touches a real remote, and therefore the only one gated by
`00-preflight.md`'s environment safety classification (see
`devops-team:devops-findings-protocol` and the `devops-qa` agent for the exact gate). When it's
safe to run — against an `ephemeral-sandbox` target only:

```bash
# Trigger the workflow against the sandbox target (a PR-preview environment, a
# sandbox/ci-test environment with a confirmed teardown step, or a scratch registry
# namespace).
gh workflow run <workflow> --ref <feature-branch>
gh run watch                                          # observe job graph to completion

# Verify the promotion gate and rollback trigger behave as specified (see
# devops-team:release-strategies): force the health-check condition to fail in the sandbox
# and confirm promotion halts / rollback fires.

# Always tear down what was created:
docker manifest rm <scratch-registry>/<feature>:sandbox   # or the platform's equivalent
```

Always tear down — a leaked scratch registry namespace or an un-closed preview environment is
itself a finding-worthy leak, and leaves cost/attack-surface behind, exactly as an un-torn-down
`kind` cluster would in `platform-team`'s pipeline.

## Checklist
- [ ] `actionlint`/`yamllint` and `hadolint` run clean (or every finding is triaged).
- [ ] A local sandbox dry-run (`act` or the platform's equivalent) completed and used only
      synthetic secret values.
- [ ] The publish plan is resolved and reported without an actual `docker push` or registry
      write.
- [ ] Live sandbox verification, if it ran, targeted only an `ephemeral-sandbox` classification
      and tore down everything it created.
