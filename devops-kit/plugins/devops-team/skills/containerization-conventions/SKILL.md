---
name: containerization-conventions
description: Use when writing, structuring, or reviewing Dockerfiles and container image build/publish steps. Encodes multi-stage build, base-image, tagging, and SBOM idioms the whole team must follow.
---

# Containerization conventions

Authoritative baseline for how a container image is built in this workspace. Cite
`docs.docker.com` and the OCI specifications when a downstream artifact needs a source (see
`devops-team:authoritative-references`).

## Multi-stage builds

- Separate the **build** stage (full toolchain, dependency install, compile) from the
  **runtime** stage (only what's needed to run the built artifact). Copy just the built
  artifact across the stage boundary (`COPY --from=build /app/dist /app`).
- Order Dockerfile instructions least-to-most-frequently-changed so layer caching is effective:
  dependency manifests and `install` before application source; application source before the
  final `COPY . .`.

## Base images

- Pin the base image to a digest, not a floating tag: `FROM node:20.11.1-slim@sha256:...`, not
  `FROM node:latest` or even `FROM node:20`. A floating tag makes today's build silently
  different from tomorrow's.
- Prefer a minimal runtime base (a distroless image, `-slim`/`-alpine` variant, or a
  from-scratch static binary) over a full OS image for the runtime stage — smaller attack
  surface, smaller image, faster pull.
- Run as a **non-root** user in the runtime stage (`USER 10001` or a named non-root user
  created in the build); do not rely on the base image's default user without checking it.

## `.dockerignore`

- Exclude anything not needed for the build context: `.git`, local env files, test fixtures,
  `node_modules`/build caches that get reinstalled inside the container. A missing
  `.dockerignore` entry for `.env*` is a common path for a secret to leak into a build context
  or, worse, a layer.

## Tagging and versioning

- Tag every published image with an immutable identifier — a content digest, a git SHA, or a
  semver tag cut from a tagged release — never publish only `:latest`. `:latest` may exist as a
  convenience pointer, but the pipeline and any deploy step reference the immutable tag/digest.
- Follow whatever tagging scheme `00-preflight.md` detected as already in use; propose one and
  mark it `[ASSUMPTION]` only if the repo has none yet.

## SBOM and provenance

- Generate a Software Bill of Materials (SBOM) as part of the build step (e.g. `docker buildx
  build --sbom=true`, or a dedicated SBOM generator) and attach/publish it alongside the image.
- Sign the image (cosign/sigstore) at publish time when the architecture's ADR calls for it —
  see `devops-team:devops-security` for the signing/verification workflow.

## Vulnerability scanning

- Scan the built image before it is eligible to publish; wire the scan's failure threshold
  (e.g. any Critical/High CVE with a fix available) to actually fail the pipeline step, not
  merely log a warning that nobody reads.

## Checklist
- [ ] Multi-stage build separates build toolchain from runtime.
- [ ] Base image pinned to a digest; runtime stage runs as non-root.
- [ ] `.dockerignore` excludes VCS metadata, env files, and test fixtures.
- [ ] Published image carries an immutable tag/digest, not only `:latest`.
- [ ] SBOM generated; image signed where the ADR calls for it.
- [ ] Vulnerability scan runs and its failure threshold actually gates the pipeline.
