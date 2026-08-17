---
name: authoritative-references
description: Use whenever a technical or architectural claim needs a citation, or when deciding whether a source is trustworthy. Provides the allowlist of authoritative sources to cite and an explicit list of sources that must never be cited as authority.
---

# Authoritative references

Operating rule (workspace principle #3 and #8): **every load-bearing technical or architectural claim must cite an authoritative source, or be marked `[ASSUMPTION]`.** Cite official documentation, specifications, and primary references. **Never cite blogs, forum answers, or unversioned tutorials as authority.** If you cannot source a claim from the allowlist, say so explicitly rather than presenting it as fact.

## Allowlist — cite these

| Domain / source | Use for | URL |
|---|---|---|
| Spring reference docs | Spring Boot, Framework, Data JPA, Security behavior and config | https://docs.spring.io |
| Spring guides | Task-oriented, version-tagged how-tos | https://spring.io/guides |
| Jakarta EE specs | Persistence (JPA), Bean Validation, Servlet, CDI semantics | https://jakarta.ee/specifications/ |
| OWASP ASVS | Verification requirements for security controls | https://owasp.org/www-project-application-security-verification-standard/ |
| OWASP Cheat Sheet Series | Concrete guidance (password storage, SQL injection, JWT, CSRF, etc.) | https://cheatsheetseries.owasp.org |
| Oracle Java SE docs / JLS | Java language and standard-library behavior | https://docs.oracle.com/en/java/javase/ |
| *Effective Java* (Bloch) | Java design idioms; cite by item number | (book — cite "Effective Java, Item N") |
| RFCs | Wire/format standards, e.g. RFC 9457 (Problem Details), RFC 6749 (OAuth2), RFC 7519 (JWT) | https://www.rfc-editor.org |
| Testcontainers / JUnit 5 / AssertJ docs | Testing framework behavior | https://java.testcontainers.org, https://junit.org/junit5/docs, https://assertj.github.io/doc/ |

Prefer, in order: the project's own `references/` material or Context7 → vendor/official docs → specs/RFCs → the book references above. Match the **version** to the project (e.g. Spring Boot 3.x, Spring Security 6.x); an answer for an old major version can be wrong.

## NON-authoritative — never cite as authority

These may help you *find* an idea, but they are not evidence. Do not put them in an ADR, audit finding, or spec as the basis for a decision.

- Personal or company **blogs** (including well-known ones).
- **Baeldung, DZone, Medium, dev.to** and similar tutorial aggregators — treating Baeldung as authority is a specific anti-pattern to avoid; verify the underlying claim in the official docs instead.
- **Stack Overflow / forum / Reddit / Discord** answers.
- **Unversioned tutorials** or posts with no stated Spring/Jakarta version.
- **AI/model memory** — including your own — presented as fact without a source.
- LLM-generated summaries of docs (cite the doc, not the summary).

If the only source you can find for a claim is on this list, treat the claim as **unverified**: mark it `[ASSUMPTION]`, note that it needs confirmation against official docs, and do not let a downstream role rely on it as settled.

## How to cite

- Link the specific page/section, not just the domain: `Spring Security Reference — Password Storage (docs.spring.io/spring-security/reference/features/authentication/password-storage.html)`.
- For OWASP, name the sheet: `OWASP Cheat Sheet Series — Password Storage`.
- For *Effective Java*, name the item: `Effective Java, Item 17: Minimize mutability`.
- For RFCs, give the number and section: `RFC 9457 §3`.
