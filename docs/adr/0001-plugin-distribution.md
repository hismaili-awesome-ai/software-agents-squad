# ADR-0001: One kit-neutral marketplace for the whole repository

- **Status:** Accepted
- **Date:** 2026-08-08

## Context

This repository is a catalog of several independent kits — `spring-boot-kit`,
`platform-engineering-kit`, `devops-kit`, `frontend-kit` — each shipping one plugin. Users install
a plugin either **locally** (clone the repo, register the marketplace from a path) or **remotely**
(`npx` against the hosted git URL, no clone).

The original layout named the repo-root marketplace after the first kit that existed
(`spring-boot-kit`) and gave some kits their own `marketplace.json` as well. Two problems
followed:

1. The catalog's name was semantically wrong once it served more than one kit.
2. The same plugin had **two different refs** depending on how it was installed — one resolved
   through the per-kit marketplace, the other through the repo-root one. Install instructions,
   `enabledPlugins` entries and troubleshooting all forked on installation method.

Per-kit *remote* marketplaces were not an available fix: Claude Code (v2.1.226 at the time of
this decision) allows one remotely-addable marketplace per repository, and
`claude plugin marketplace add` has no path or subdirectory option for a remote URL.

## Options considered

1. **Keep per-kit marketplaces, accept two refs per plugin.** No work, but every install
   instruction has to branch on method and the two refs drift.
2. **Split each kit into its own repository.** One marketplace each, refs unambiguous — at the
   cost of losing the shared `bin/install.js`, the shared charter in `CLAUDE.md`, and the ability
   to evolve the kits together. Premature for a workspace this size.
3. **One kit-neutral marketplace at the repo root, registered by both install paths.** Chosen.

## Decision

A single repo-root marketplace named **`software-factory`** — deliberately kit-neutral, so it
describes the catalog rather than any one of its contents. Per-kit `marketplace.json` files are
removed. Both `install-local.sh` scripts and `bin/install.js` register the repository root, so a
plugin's ref is **identical local and remote**:

```
spring-boot-team@software-factory
platform-team@software-factory
devops-team@software-factory
```

`bin/install.js` gained a `--plugin` flag to select which plugin from the catalog to install.

## Consequences

- One ref per plugin, whatever the installation method. Instructions stop branching.
- Adding a kit means adding one entry to the root `.claude-plugin/marketplace.json` and nothing
  else — see [ADR-0002](./0002-platform-team-plugin.md) for the first application of that.
- The catalog name is now independent of its contents, so it survives kits being added or
  removed.
- Users who installed before this change hold a stale ref and must re-register the marketplace.
- **Known gap:** `frontend-kit` still carries its own `.claude-plugin/marketplace.json` and has no
  entry in the root catalog. It has not been migrated to this decision.
