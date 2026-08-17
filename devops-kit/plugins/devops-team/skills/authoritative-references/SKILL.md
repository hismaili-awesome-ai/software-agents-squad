---
name: authoritative-references
description: Use whenever a technical or architectural claim needs a citation, or when deciding whether a source is trustworthy. Provides the allowlist of authoritative sources to cite and an explicit list of sources that must never be cited as authority.
---

# Authoritative references

Operating rule (workspace principle #3 and #8): **every load-bearing technical or
architectural claim must cite an authoritative source, or be marked `[ASSUMPTION]`.** Cite
official documentation, specifications, and primary references. **Never cite blogs, forum
answers, or unversioned tutorials as authority.** If you cannot source a claim from the
allowlist, say so explicitly rather than presenting it as fact.

## Allowlist — cite these

| Domain / source | Use for | URL |
|---|---|---|
| GitHub Actions documentation | Workflow syntax, permissions, OIDC, environments, reusable workflows | https://docs.github.com/en/actions |
| GitLab CI/CD documentation | Pipeline syntax, rules, environments, protected branches | https://docs.gitlab.com/ee/ci/ |
| Docker documentation | Dockerfile reference, BuildKit, image format | https://docs.docker.com |
| Open Container Initiative (OCI) specifications | Image/runtime/distribution spec behavior | https://github.com/opencontainers/ |
| SLSA (Supply-chain Levels for Software Artifacts) | Provenance levels, build-integrity requirements | https://slsa.dev |
| sigstore / cosign documentation | Image/artifact signing and verification semantics | https://docs.sigstore.dev, https://github.com/sigstore/cosign |
| CIS Docker Benchmark | Container/host security control baselines, numbered | https://www.cisecurity.org/benchmark/docker |
| OWASP CI/CD Security Top 10 | CI/CD-specific threat categories and mitigations | https://owasp.org/www-project-top-10-ci-cd-security-risks/ |
| OWASP ASVS / Cheat Sheet Series | Application-layer security touched incidentally (secrets, injection) | https://owasp.org/www-project-application-security-verification-standard/, https://cheatsheetseries.owasp.org |
| OpenTelemetry documentation & specification | Instrumentation semantics, signal types, semantic conventions | https://opentelemetry.io/docs/ |
| Prometheus documentation | Metric types, PromQL, alerting rule semantics | https://prometheus.io/docs/ |
| Google SRE Book & SRE Workbook | SLI/SLO/error-budget theory, incident-response and postmortem practice | https://sre.google/books/ |
| Argo Rollouts / Flagger documentation | Progressive-delivery (canary/blue-green) controller semantics, referenced only — manifest authorship is platform-team's | https://argo-rollouts.readthedocs.io, https://docs.flagger.app |
| Cloud provider official docs (AWS/GCP/Azure) | Provider-specific CI/registry/observability service behavior | https://docs.aws.amazon.com, https://cloud.google.com/docs, https://learn.microsoft.com/azure |
| RFCs | Wire/format standards relevant to the pipeline (e.g. RFC 8446 TLS 1.3, RFC 6238 TOTP for token handling) | https://www.rfc-editor.org |

## Retrievability — an allowlisted source you cannot fetch

Being on the allowlist does not mean `WebFetch` can reach it. Verified against these sources:

| Source | `WebFetch` status |
|---|---|
| docs.github.com, docs.gitlab.com, docs.docker.com, opentelemetry.io, prometheus.io, slsa.dev, docs.sigstore.dev | retrievable |
| sre.google | retrievable |
| CIS Docker Benchmark PDF | registration-walled |
| OWASP CI/CD Security Top 10 page | retrievable, but confirm the current revision — this project moved between draft and 1.0 with reordered categories |

When a source is authoritative but unreachable, you have exactly two honest options: cite it
only for something you can state without reading it (the document and section *title*, not an
invented number/section), or mark the claim `[ASSUMPTION]` and say it needs human verification
against the paywalled/blocked document. **Never** fill the gap from memory and present it as a
citation — an unreachable source is the single most likely place for a fabricated-but-
plausible reference to enter an ADR or audit finding.

Prefer, in order: the project's own `references/` material or Context7 → vendor/official docs
→ specs/benchmarks/RFCs. Match the **version** to the environment `00-preflight.md` detected
(e.g. GitHub Actions' current `permissions:` defaults, a specific cosign major version) — CI
platform defaults and signing tooling both change across versions.

## NON-authoritative — never cite as authority

These may help you *find* an idea, but they are not evidence. Do not put them in an ADR, audit
finding, or spec as the basis for a decision.

- Personal or company **blogs** (including well-known DevOps/SRE ones).
- **Medium, DZone, dev.to** and similar tutorial aggregators, and vendor marketing pages that
  aren't the primary product documentation.
- **Stack Overflow / forum / Reddit / Discord** answers.
- **Unversioned tutorials** or posts with no stated CI-platform/Docker/OTel version.
- **AI/model memory** — including your own — presented as fact without a source. GitHub
  Actions and GitLab CI syntax, permission defaults, and OTel semantic conventions all move
  fast enough that memory alone is routinely stale.
- LLM-generated summaries of docs (cite the doc, not the summary).

If the only source you can find for a claim is on this list, treat the claim as
**unverified**: mark it `[ASSUMPTION]`, note that it needs confirmation against official docs,
and do not let a downstream role rely on it as settled.

## How to cite

- Link the specific page/section, not just the domain: `GitHub Actions docs — Assigning
  permissions to jobs (docs.github.com/en/actions/security-guides/automatic-token-authentication)`.
- For the CIS Docker Benchmark, name the control number **and** its matching title — verify the
  pairing against the benchmark itself, never from memory.
- For SLSA, name the specific level (`SLSA Build Level 3`) and the requirement it satisfies,
  not just "SLSA" as a blanket claim.
- For the OWASP CI/CD Security Top 10, name the risk ID and title (e.g. `CICD-SEC-4 — Poisoned
  Pipeline Execution`).
- For RFCs, give the number and section: `RFC 8446 §4.2`.
