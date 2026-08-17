#!/usr/bin/env bash
#
# Enables the devops-team plugin in THIS repository only: registers the local
# marketplace and writes project-local .claude/settings.local.json, touching nothing
# under ~/.claude. Idempotent.
#
# Usage:  bash devops-kit/install-local.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SETTINGS_DIR="$REPO_ROOT/.claude"
SETTINGS_FILE="$SETTINGS_DIR/settings.local.json"
MARKETPLACE="software-factory"
PLUGIN_REF="devops-team@${MARKETPLACE}"

cd "$REPO_ROOT"

echo "==> devops-kit local install"
echo "    repo root:     $REPO_ROOT"
echo "    settings file: $SETTINGS_FILE  (project scope only)"
echo

if ! command -v claude >/dev/null 2>&1; then
  echo "!! 'claude' CLI not found on PATH. Install Claude Code, then re-run." >&2
  echo "   You can also install manually — see devops-kit/README.md." >&2
  exit 1
fi

echo "==> Registering local marketplace: . (repo root, '$MARKETPLACE')"
claude plugin marketplace add . || \
  echo "   (marketplace may already be registered — continuing)"

if ! command -v jq >/dev/null 2>&1; then
  echo "!! 'jq' not found. Enable the plugin and add permissions manually per README.md." >&2
  exit 1
fi

mkdir -p "$SETTINGS_DIR"
[ -f "$SETTINGS_FILE" ] || echo '{}' > "$SETTINGS_FILE"

# jq merge rather than overwrite, so any existing project settings are preserved.
# Note deliberately what is NOT here: no blanket allow for `docker push`, `gh workflow
# run`, or any deploy CLI against a real target — those stay subject to per-call
# approval on top of the agent-level guardrails (see docs/DESIGN.md).
TMP="$(mktemp)"
jq \
  --arg plugin "$PLUGIN_REF" \
  '
  .enabledPlugins = ((.enabledPlugins // {}) + { ($plugin): true })
  | .permissions = (.permissions // {})
  | .permissions.allow = ((.permissions.allow // []) + [
      "Bash(command -v:*)",
      "Bash(actionlint:*)",
      "Bash(yamllint:*)",
      "Bash(hadolint:*)",
      "Bash(act -n:*)",
      "Bash(docker build:*)",
      "Bash(docker inspect:*)",
      "Bash(docker manifest:*)",
      "Bash(cosign verify:*)",
      "Bash(gh run:*)",
      "Bash(gh workflow list:*)",
      "Bash(git diff:*)",
      "WebFetch(domain:docs.github.com)",
      "WebFetch(domain:docs.gitlab.com)",
      "WebFetch(domain:docs.docker.com)",
      "WebFetch(domain:slsa.dev)",
      "WebFetch(domain:docs.sigstore.dev)",
      "WebFetch(domain:opentelemetry.io)",
      "WebFetch(domain:prometheus.io)",
      "WebFetch(domain:sre.google)",
      "WebFetch(domain:argo-rollouts.readthedocs.io)",
      "WebFetch(domain:docs.flagger.app)",
      "WebFetch(domain:cisecurity.org)",
      "WebFetch(domain:owasp.org)"
    ] | unique)
  ' "$SETTINGS_FILE" > "$TMP"
mv "$TMP" "$SETTINGS_FILE"

echo "==> Enabled $PLUGIN_REF and added project-local, read-only/static permissions."
echo
echo "Done. Restart Claude Code (or run /plugin) so the plugin, its agents,"
echo "and the /devops-feature and /devops-audit commands load in THIS repo."
echo
echo "Verify:"
echo "  - /plugin   should show devops-team enabled (this project only)"
echo "  - /agents   should list the devops-* agents (Preflight, Specifier, Architect,"
echo "              SME, Implementer, QA, Auditor, Triage)"
echo "  - ~/.claude was NOT modified for activation."
echo
echo "Note: this plugin never runs 'docker push' against a real/non-ephemeral registry or"
echo "triggers a real deploy on your behalf without a live-verification safety gate"
echo "(ephemeral-sandbox only) — see docs/DESIGN.md for the full safety-boundary reasoning."
