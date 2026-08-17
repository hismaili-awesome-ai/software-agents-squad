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
| Kubernetes documentation | API resources, concepts, RBAC, NetworkPolicy, Pod Security Standards | https://kubernetes.io/docs/ |
| Kubernetes Enhancement Proposals (KEPs) | Behavior of a newer/beta API before it's fully documented | https://github.com/kubernetes/enhancements |
| Red Hat OpenShift documentation | Routes, SCCs, ImageStreams/BuildConfigs, Projects, OpenShift-specific behavior | https://docs.redhat.com/en/documentation/openshift_container_platform/ (legacy `docs.openshift.com` URLs 301-redirect here) |
| Istio documentation | VirtualService/DestinationRule/Gateway, PeerAuthentication/AuthorizationPolicy, mTLS behavior | https://istio.io/latest/docs/ |
| HashiCorp Terraform documentation & registry | Provider/resource schemas, state, backend behavior, module conventions | https://developer.hashicorp.com/terraform, https://registry.terraform.io |
| Argo CD documentation | Application CR, sync/prune/self-heal semantics | https://argo-cd.readthedocs.io |
| Flux documentation | Kustomization/HelmRelease CRs, reconciliation behavior | https://fluxcd.io/flux/ |
| Open Policy Agent / Conftest documentation | Rego policy semantics, conftest usage | https://www.openpolicyagent.org/docs, https://www.conftest.dev |
| CIS Benchmarks (Kubernetes, and the relevant cloud provider) | Security control baselines, numbered per benchmark | https://www.cisecurity.org/benchmark/kubernetes |
| NSA/CISA Kubernetes Hardening Guidance | Cluster-hardening controls (network separation, authN/authZ, audit logging, upgrades) | https://www.cisa.gov (search "Kubernetes Hardening Guidance") |
| Kubernetes Pod Security Standards | Privileged/Baseline/Restricted pod-level control definitions | https://kubernetes.io/docs/concepts/security/pod-security-standards/ |
| Helm documentation | Chart structure, templating, hooks, values | https://helm.sh/docs/ |
| Kustomize documentation | Base/overlay model, patches, generators | https://kubectl.docs.kubernetes.io/references/kustomize/ |
| Cloud provider official docs (AWS/GCP/Azure) | Provider-specific resource behavior when Terraform targets them | https://docs.aws.amazon.com, https://cloud.google.com/docs, https://learn.microsoft.com/azure |
| OWASP ASVS / Cheat Sheet Series | Application-layer security touched incidentally (secrets, injection) | https://owasp.org/www-project-application-security-verification-standard/, https://cheatsheetseries.owasp.org |
| RFCs | Wire/format standards relevant to the workload (e.g. RFC 8446 TLS 1.3) | https://www.rfc-editor.org |

## Retrievability — an allowlisted source you cannot fetch

Being on the allowlist does not mean `WebFetch` can reach it. Verified against these sources:

| Source | `WebFetch` status |
|---|---|
| kubernetes.io, istio.io, developer.hashicorp.com | retrievable |
| docs.openshift.com | 301-redirects to docs.redhat.com (cross-host; refetch the redirect target) |
| docs.redhat.com | blocks automated fetches (HTTP 403) |
| cisa.gov / media.defense.gov (NSA/CISA guidance PDF) | blocks automated fetches (HTTP 403) |
| CIS Benchmark PDFs | registration-walled |

When a source is authoritative but unreachable, you have exactly two honest options: cite it
only for something you can state without reading it (the document and section *title*, not an
invented number/section), or mark the claim `[ASSUMPTION]` and say it needs human verification
against the paywalled/blocked document. **Never** fill the gap from memory and present it as a
citation — an unreachable source is the single most likely place for a fabricated-but-
plausible reference to enter an ADR or audit finding.

Prefer, in order: the project's own `references/` material or Context7 → vendor/official docs
→ specs/benchmarks/RFCs. Match the **version** to the environment `00-preflight.md` detected
(e.g. Kubernetes 1.29, Istio 1.22); an answer for an old major version can be wrong — API
groups and defaults (like Pod Security admission behavior) have changed across versions.

## NON-authoritative — never cite as authority

These may help you *find* an idea, but they are not evidence. Do not put them in an ADR, audit
finding, or spec as the basis for a decision.

- Personal or company **blogs** (including well-known cloud-native ones).
- **Medium, DZone, dev.to** and similar tutorial aggregators, and vendor marketing pages that
  aren't the primary product documentation.
- **Stack Overflow / forum / Reddit / Discord** answers.
- **Unversioned tutorials** or posts with no stated Kubernetes/Istio/Terraform version.
- **AI/model memory** — including your own — presented as fact without a source. Kubernetes
  and Istio APIs move fast enough (alpha → beta → GA, field renames) that memory alone is
  routinely stale.
- LLM-generated summaries of docs (cite the doc, not the summary).

If the only source you can find for a claim is on this list, treat the claim as
**unverified**: mark it `[ASSUMPTION]`, note that it needs confirmation against official docs,
and do not let a downstream role rely on it as settled.

## How to cite

- Link the specific page/section, not just the domain: `Kubernetes docs — Network Policies
  (kubernetes.io/docs/concepts/services-networking/network-policies/)`.
- For CIS, name the control number **and** its matching title — verify the pairing against the
  benchmark itself, never from memory. Two correct examples: `CIS Kubernetes Benchmark 5.2.5 —
  Minimize the admission of containers wishing to share the host network namespace`, and
  `CIS Kubernetes Benchmark 5.3.2 — Ensure that all Namespaces have NetworkPolicies defined`.
  Section 5.2 covers Pod Security and 5.3 covers Network Policies/CNI — a number/title
  mismatch is a hallucinated citation even when both halves exist independently.
- For NSA/CISA guidance, cite the document and the section **title**: `NSA/CISA Kubernetes
  Hardening Guidance — Network separation and hardening`. Do not invent a section number you
  have not read in the document itself.
- For Pod Security Standards, name the level: `Kubernetes Pod Security Standards — Restricted`.
- For RFCs, give the number and section: `RFC 8446 §4.2`.
