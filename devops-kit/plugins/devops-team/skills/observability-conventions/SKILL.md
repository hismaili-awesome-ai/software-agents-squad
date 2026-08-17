---
name: observability-conventions
description: Use when designing or specifying instrumentation, metrics, logs, traces, SLIs/SLOs, or alerting rules for a service. Encodes the three-pillars instrumentation model and Google SRE-aligned SLO/alerting idioms. The underlying observability-backend infrastructure (Prometheus/Grafana cluster deployment) is platform-team's domain; this skill covers what an application/pipeline instruments and how alerts are designed.
---

# Observability conventions

Instrumentation and alerting idioms grounded in OpenTelemetry semantic conventions and the
Google SRE Book (see `devops-team:authoritative-references`).

## The three pillars

- **Metrics** — numeric, aggregatable over time (request rate, error rate, latency
  histogram, saturation). Use OpenTelemetry's semantic conventions for metric naming rather
  than inventing one per service, so dashboards and alerts compose across services.
- **Logs** — structured (JSON or a defined schema), not free-text — a log line a machine
  cannot parse cannot be alerted on or correlated. Include a trace ID on every log line emitted
  inside a traced request, so a log and a trace can be pivoted between.
- **Traces** — a request's path across services, with spans named consistently
  (`<verb> <resource>`, per OpenTelemetry conventions) and propagated context (`traceparent`
  header or the platform's native equivalent) across every service hop, including asynchronous
  ones (queue producer/consumer).

Instrument at the boundary (inbound request, outbound call, queue publish/consume) first — that
is where the highest-value signal for both metrics and traces lives; instrument business logic
detail only where a stated NFR needs it.

## SLIs, SLOs, and error budgets

- A **Service Level Indicator (SLI)** is a specific, measured proportion (e.g. "proportion of
  requests served in <300ms", "proportion of requests that did not 5xx"). State the exact
  measurement (which endpoint(s), which percentile) — a vague SLI cannot be alerted on
  correctly.
- A **Service Level Objective (SLO)** is a target for that SLI over a window (e.g. "99.9% of
  requests in the last 28 days served in <300ms"). Only define an SLO the spec's NFRs actually
  ask for — inventing an aspirational SLO nobody committed to is a design smell (YAGNI applied
  to reliability targets).
- The **error budget** (100% − SLO) is what alerting burns against. Prefer a **burn-rate**
  alert (how fast the budget is being consumed) over a static threshold alert — it distinguishes
  "briefly over budget, recovers" from "on track to exhaust the budget this window," which a
  flat threshold cannot.

## Alert design

- **Alert on symptoms, not causes.** Page on "error rate exceeded the SLO's burn-rate
  threshold" (a user-visible symptom), not on "CPU is at 80%" (a cause that may or may not
  matter yet). A cause-based alert that isn't yet a symptom belongs on a dashboard, not a page.
- **Every alert that pages must be actionable.** If there is nothing a human can do in response
  beyond "wait and see," it should not page — route it to a ticket/dashboard instead.
- **Route by severity, not by convenience.** A page wakes someone up; reserve it for
  SLO-threatening or already-user-impacting conditions. A ticket-routed alert is for something
  that needs attention but not at 3am.
- **Every paging alert has a runbook.** See `devops-team:incident-response-conventions` — an
  alert without a linked runbook forces the responder to re-derive context under pressure,
  which is exactly when mistakes happen.

## What this pipeline instruments vs what platform-team provisions

This kit's Implementer wires an application/pipeline's instrumentation (OTel SDK setup, metric/
span emission, alert-rule definitions expressed in the backend's rule syntax) against
whichever observability backend `00-preflight.md` detected. It does not provision the
Prometheus/Grafana/collector *infrastructure* itself — that cluster-level deployment is
`platform-team`'s domain. State this boundary explicitly if a feature's observability request
implies infrastructure that does not yet exist.

## Checklist
- [ ] Metrics/traces follow OpenTelemetry semantic conventions, not an invented per-service
      scheme.
- [ ] Logs are structured and carry a trace ID inside traced requests.
- [ ] Every SLO defined traces back to a stated NFR — none are invented.
- [ ] Alerting uses burn-rate (or an equivalently justified) thresholds, not a bare static
      threshold, for SLO-backed alerts.
- [ ] Every paging alert is symptom-based, actionable, and has a linked runbook.
- [ ] The observability-backend-infrastructure boundary with platform-team is stated, not
      blurred.
