# awesome-ai-setup

A blueprint for an AI-assisted coding workspace where a **team of specialized AI agents** — not a single chat window — designs, implements, documents, and audits software together, as deterministically and cheaply as the task allows.

This repo is where I record and evolve the skills, agents, plugins, configs, and reference material I actually use to run that workspace day to day.

## Why

Talking to one large model in one long chat is expensive, context-hungry, and prone to hallucination and drift. The alternative here is a **pipeline of narrow, accountable roles**, each backed by the cheapest model/tool that can do the job correctly, with explicit handoffs and verification between them — closer to how a real engineering team works than how a chatbot works.

## Goals

1. **Manage cost efficiently** — route each subtask to the cheapest sufficient model (including local models), not the biggest one by default.
2. **Optimize context usage** — every agent gets only the context it needs for its task, nothing more.
3. **Eliminate hallucination** — decisions and claims are grounded in authoritative sources and verified by a downstream role, not taken on faith.
4. **Eliminate comment pollution** — code communicates through naming and structure; comments exist only for non-obvious *why*.
5. **Produce high-quality code and documentation** — as a first-class deliverable, not an afterthought.
6. **Respect established principles** — Clean Code, Clean Architecture, SOLID, DRY, YAGNI, ACID, TDD, DDD.
7. **Design and document deliberately** — using C4, UML, WBS/ABS, and ADRs, tailored to the client's actual context rather than boilerplate.
8. **Decide from authoritative sources** — official docs, specs, and primary references, not guesses or stale training data.
9. **Run this as a real, auditable team** — a pipeline of agents/skills/plugins, each doing one job with the most deterministic and cost-effective model or tool for it, preferring local inference (Ollama, MLX) whenever it's sufficient, with every stage's output reviewed by the next.

## The agent team

The workspace is organized as a pipeline of roles. Each role has a narrow mandate, a defined input/output contract, and hands off to the next role rather than trying to do everything in one pass.

| Role | Mandate |
|---|---|
| **Stakeholder / Specifier** | Turns raw intent into a detailed specification (e.g. via spec-writing skills such as spec-kit). Owns *what* and *why*. |
| **Architect** | Reflects on the stakeholder's needs against authoritative sources, produces HLD/LLD, raises Architectural Questions and ADRs, iterates as answers come in, and later validates that implementer and documenter output matches the design. |
| **Subject Matter Expert (SME)** | Turns the architect's design into a detailed technical spec implementable with low effort and low budget. |
| **Implementer** | Builds exactly what the SME specified — no more, no less. |
| **QA** | Verifies the implementation against the stakeholder's spec and the architect's design, and raises violations. |
| **Auditor** | Reviews the code against best practices, security, and design principles, independent of whether it "works." |

Each stage is a candidate for a dedicated agent, skill, or plugin — backed by whichever model or tool is most deterministic and least expensive for that specific job (a local Ollama/MLX model where that's enough, a larger hosted model only where the task needs it). The output of every stage is auditable: you can see what each role produced and why, not just the final diff.

## Design methods

- **C4** — context/container/component/code diagrams for architecture at the right altitude.
- **UML** — for behavior and structure where a diagram beats prose.
- **WBS / ABS** — work and architecture breakdown for scoping and estimation.
- **ADRs** — every non-obvious architectural decision recorded with context, options considered, and rationale.

## Status

This is a living reference, evolving alongside my day-to-day work. Expect the agent/skill/plugin inventory and the concrete pipeline implementation to grow incrementally rather than arrive all at once.

## Working in this repo

See [`CLAUDE.md`](./CLAUDE.md) for the operating rules AI agents (including Claude Code) follow when contributing here.
