---
description: Run only the frontend-auditor against existing frontend code the user points at, producing an accessibility/security/performance/design audit report with authoritative citations. Use for a standalone review without running the full pipeline.
---

# /frontend-audit

Audit existing code — no spec, design, or implementation stage. Delegate to the
**frontend-auditor** agent.

**Target:** $ARGUMENTS
(a path, component, file, or snippet the user wants audited; if empty, ask what to audit.)

## Steps

1. Resolve the target into concrete files/paths.
2. Dispatch **frontend-auditor** with that code as its input. Instruct it to write its
   report to `docs/pipeline/<target-or-adhoc>/06-audit-report.md`, or, for a loose snippet
   with no project, to return the findings inline.
3. The auditor must, per its mandate: enumerate findings by severity (Critical/High/
   Medium/Low), cite `file:line` for each, attach an **authoritative citation** (WCAG 2.2
   success criterion, MDN, official framework docs, OWASP Cheat Sheet) per finding, and give
   a one-line fix. It covers accessibility (semantic HTML, ARIA, keyboard, contrast),
   client-side security (XSS, secrets in bundle, dependency risk), performance (bundle size,
   re-renders), design (component reuse, token adherence, DRY/YAGNI), and quality (comment
   pollution, naming).

## Rules

- **Do not fix the code** — this command only reports findings.
- **Never commit/stage.**
- Every finding is evidence-backed (`file:line`) and citation-backed; no blog citations.

## Output

Report the audit path (or inline findings), the severity counts, and the blocking-issue
count.
