---
name: devops-security
description: Use when designing or reviewing security posture for a CI/CD pipeline or container image — job permission scoping, secret hygiene, supply-chain provenance, and image signing/scanning. Encodes the OWASP CI/CD Security Top 10 and SLSA/CIS Docker Benchmark-aligned defaults the team must not deviate from silently.
---

# DevOps security

Security idioms for the team, spanning the CI/CD pipeline and the container image it produces.
Every claim here traces to the OWASP CI/CD Security Top 10, SLSA, sigstore/cosign
documentation, or the CIS Docker Benchmark (see `devops-team:authoritative-references`).

## Pipeline supply-chain security (OWASP CI/CD Security Top 10)

- **Poisoned Pipeline Execution (CICD-SEC-4).** Never let an untrusted input (a fork's PR
  branch, an issue title, an externally-controlled file) be interpreted as pipeline
  configuration or shell-executed unsanitized. `pull_request_target` (GitHub) or an equivalent
  privileged trigger must never check out and execute code from the triggering fork without an
  explicit, reviewed gate.
- **Insufficient credential hygiene (CICD-SEC-6/7).** Prefer OIDC-federated, short-lived
  credentials over long-lived secrets stored in the CI platform's secret store, per
  `devops-team:ci-cd-conventions`. Where a long-lived secret is unavoidable, scope it to the
  single job/environment that needs it, not to the whole pipeline, and rotate it on a stated
  schedule.
- **Insufficient artifact integrity validation (CICD-SEC-8).** A build's inputs (dependencies,
  base images, third-party actions) should be pinned (lockfile, digest, commit SHA) so the same
  pipeline run produces the same artifact given the same inputs — an unpinned dependency is an
  unreviewed supply-chain injection point.
- **Third-party action/plugin risk (CICD-SEC-9).** Pin every third-party action/template to a
  commit SHA. A mutable tag (`@v3`, `@main`) can be repointed by the action's maintainer (or an
  attacker who compromises their account) to different code without your repository changing
  at all.

## Secrets in CI

- **Never a plaintext secret value** committed to a workflow file, Dockerfile `ARG`/`ENV`, or
  test fixture — this is a Critical finding regardless of layer.
- A secret baked into an image build layer (via `ARG` or a build step that writes it to a file
  later removed) persists in that layer's history even after a later layer deletes the file —
  use BuildKit secret mounts (`--mount=type=secret`) so the secret never lands in a committed
  layer at all.
- A secret's transformed form (base64-decoded, re-encoded, partially redacted) is still a
  secret — CI platforms mask known raw secret values in logs automatically, but not derived
  forms; never echo one, even "for debugging."

## Supply-chain provenance (SLSA)

- State the target SLSA Build Level (per the architecture's ADR) explicitly rather than
  claiming "supply-chain secure" without a level. Level 1 requires a documented build process;
  Level 2 requires a hosted, tamper-resistant build service generating provenance; Level 3
  requires the build service itself to be non-forgeable-provenance and isolated between builds.
- Generate and publish build provenance (attestation) alongside the artifact when the target
  level requires it, rather than only signing the artifact itself — signing proves the artifact
  wasn't tampered with after signing; provenance proves *how* it was built.

## Image signing and verification (sigstore/cosign)

- Sign every published image with cosign (or the equivalent the ADR names) using
  keyless/OIDC-based signing where the CI platform supports it, rather than managing a
  long-lived signing key as another secret to protect.
- State the verification policy explicitly (who/what verifies the signature before deploying,
  and what happens on a verification failure) — a signed image nobody verifies provides no
  actual protection, only an audit trail.

## Container/host security (CIS Docker Benchmark)

- Run containers as non-root (per `devops-team:containerization-conventions`); this is also a
  CIS Docker Benchmark control, not just a containerization-hygiene preference.
- Do not mount the Docker socket (`/var/run/docker.sock`) into a build or CI job container
  unless the job genuinely needs to orchestrate sibling containers — a mounted socket grants
  effective host root.
- Scan images for known-vulnerable packages before publish; fail the pipeline on a
  Critical/High CVE with an available fix, per `devops-team:containerization-conventions`.

## Checklist
- [ ] No untrusted input (fork PR, external file) is interpreted as pipeline config or
      shell-executed without a reviewed gate.
- [ ] Short-lived OIDC credentials used where available; any long-lived secret is scoped and
      rotated on a stated schedule.
- [ ] Every dependency, base image, and third-party action/template is pinned (lockfile,
      digest, or commit SHA).
- [ ] No secret value or its transformed form appears in a log, a committed file, or an image
      layer.
- [ ] The target SLSA Build Level is stated, and provenance/attestation is generated to match.
- [ ] Published images are signed; a verification policy is stated for what happens before
      deploy.
- [ ] No CI job container mounts the Docker socket without a stated need.
