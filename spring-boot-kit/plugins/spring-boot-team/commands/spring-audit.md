---
description: Run only the spring-auditor against existing Java/Spring Boot code the user points at, producing a security/design audit report with authoritative citations. Use for a standalone review without running the full pipeline.
---

# /spring-audit

Audit existing code — no spec, design, or implementation stage. Delegate to the **spring-auditor** agent.

**Target:** $ARGUMENTS
(a path, package, file, or snippet the user wants audited; if empty, ask what to audit.)

## Steps

1. Resolve the target into concrete files/paths under `src/` (or the provided snippet).
2. Dispatch **spring-auditor** with that code as its input. Instruct it to write its report to `docs/pipeline/<target-or-adhoc>/05-audit-report.md`, or, for a loose snippet with no project, to return the findings inline.
3. The auditor must, per its mandate: enumerate findings by severity (Critical/High/Medium/Low), cite `file:line` for each, attach an **authoritative citation** (OWASP ASVS/Cheat Sheet, Spring Security docs, Jakarta spec, or *Effective Java*) per finding, and give a one-line fix. It covers security (injection, authN/authZ, password storage, secrets, CORS/CSRF), persistence (N+1, `@Transactional`, ACID/lost-update), design (SOLID/Clean Arch/DDD), and quality (comment pollution, naming).

## Rules

- **Do not fix the code** — this command only reports findings.
- **Never commit/stage.**
- Every finding is evidence-backed (`file:line`) and citation-backed; no blog citations.

## Output

Report the audit path (or inline findings), the severity counts, and the blocking-issue count.
