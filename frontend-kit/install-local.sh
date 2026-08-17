#!/usr/bin/env bash
#
# Enables the frontend-team plugin in THIS repository only: registers the local
# marketplace and writes project-local .claude/settings.local.json, touching nothing
# under ~/.claude. Idempotent.
#
# Usage:  bash frontend-kit/install-local.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SETTINGS_DIR="$REPO_ROOT/.claude"
SETTINGS_FILE="$SETTINGS_DIR/settings.local.json"
MARKETPLACE="frontend-kit"
PLUGIN_REF="frontend-team@${MARKETPLACE}"

cd "$REPO_ROOT"

echo "==> frontend-kit local install"
echo "    repo root:     $REPO_ROOT"
echo "    settings file: $SETTINGS_FILE  (project scope only)"
echo

if ! command -v claude >/dev/null 2>&1; then
  echo "!! 'claude' CLI not found on PATH. Install Claude Code, then re-run." >&2
  echo "   You can also install manually — see frontend-kit/README.md." >&2
  exit 1
fi

echo "==> Registering local marketplace: ./frontend-kit"
claude plugin marketplace add ./frontend-kit || \
  echo "   (marketplace may already be registered — continuing)"

if ! command -v jq >/dev/null 2>&1; then
  echo "!! 'jq' not found. Enable the plugin and add permissions manually per README.md." >&2
  exit 1
fi

mkdir -p "$SETTINGS_DIR"
[ -f "$SETTINGS_FILE" ] || echo '{}' > "$SETTINGS_FILE"

# jq merge rather than overwrite, so any existing project settings are preserved.
TMP="$(mktemp)"
jq \
  --arg plugin "$PLUGIN_REF" \
  '
  .enabledPlugins = ((.enabledPlugins // {}) + { ($plugin): true })
  | .permissions = (.permissions // {})
  | .permissions.allow = ((.permissions.allow // []) + [
      "Bash(npm:*)",
      "Bash(yarn:*)",
      "Bash(pnpm:*)",
      "Bash(bun:*)",
      "Bash(npx:*)",
      "Bash(ng:*)",
      "Bash(shasum:*)",
      "Bash(sha1sum:*)",
      "WebFetch(domain:developer.mozilla.org)",
      "WebFetch(domain:www.w3.org)",
      "WebFetch(domain:web.dev)",
      "WebFetch(domain:react.dev)",
      "WebFetch(domain:nextjs.org)",
      "WebFetch(domain:angular.dev)",
      "WebFetch(domain:vuejs.org)",
      "WebFetch(domain:svelte.dev)",
      "WebFetch(domain:kit.svelte.dev)",
      "WebFetch(domain:caniuse.com)",
      "WebFetch(domain:cheatsheetseries.owasp.org)",
      "WebFetch(domain:tc39.es)",
      "WebFetch(domain:html.spec.whatwg.org)",
      "WebFetch(domain:www.rfc-editor.org)"
    ] | unique)
  ' "$SETTINGS_FILE" > "$TMP"
mv "$TMP" "$SETTINGS_FILE"

echo "==> Enabled $PLUGIN_REF and added project-local permissions."
echo
echo "Done. Restart Claude Code (or run /plugin) so the plugin, its agents,"
echo "and the /frontend-feature, /frontend-audit, and /frontend-route commands load"
echo "in THIS repo."
echo
echo "Verify:"
echo "  - /plugin   should show frontend-team enabled (this project only)"
echo "  - /agents   should list the frontend-* / react-* / angular-* agents"
echo "  - ~/.claude was NOT modified for activation."
echo
echo "Note: frontend-qa installs Playwright as a devDependency on first run if it isn't"
echo "already present, to take real screenshots and run an accessibility scan — this is"
echo "expected, one-time setup cost for the repo, not a bug."
