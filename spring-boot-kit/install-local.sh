#!/usr/bin/env bash
#
# Enables the spring-boot-team plugin in THIS repository only: registers the local
# marketplace and writes project-local .claude/settings.local.json, touching nothing
# under ~/.claude. Idempotent.
#
# Usage:  bash spring-boot-kit/install-local.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SETTINGS_DIR="$REPO_ROOT/.claude"
SETTINGS_FILE="$SETTINGS_DIR/settings.local.json"
MARKETPLACE="software-factory"
PLUGIN_REF="spring-boot-team@${MARKETPLACE}"

cd "$REPO_ROOT"

echo "==> spring-boot-kit local install"
echo "    repo root:     $REPO_ROOT"
echo "    settings file: $SETTINGS_FILE  (project scope only)"
echo

if ! command -v claude >/dev/null 2>&1; then
  echo "!! 'claude' CLI not found on PATH. Install Claude Code, then re-run." >&2
  echo "   You can also install manually — see spring-boot-kit/README.md." >&2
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
TMP="$(mktemp)"
jq \
  --arg plugin "$PLUGIN_REF" \
  '
  .enabledPlugins = ((.enabledPlugins // {}) + { ($plugin): true })
  | .permissions = (.permissions // {})
  | .permissions.allow = ((.permissions.allow // []) + [
      "Bash(./mvnw:*)",
      "Bash(mvn:*)",
      "Bash(./gradlew:*)",
      "Bash(gradle:*)",
      "Bash(command -v:*)",
      "Bash(docker info:*)",
      "Bash(podman:*)",
      "Bash(nerdctl:*)",
      "Bash(finch:*)",
      "Bash(colima:*)",
      "Bash(limactl:*)",
      "Bash(systemctl --user start podman.socket)",
      "Bash(open -a Docker)",
      "WebFetch(domain:docs.spring.io)",
      "WebFetch(domain:spring.io)",
      "WebFetch(domain:owasp.org)",
      "WebFetch(domain:jakarta.ee)"
    ] | unique)
  ' "$SETTINGS_FILE" > "$TMP"
mv "$TMP" "$SETTINGS_FILE"

echo "==> Enabled $PLUGIN_REF and added project-local permissions."
echo
echo "Done. Restart Claude Code (or run /plugin) so the plugin, its agents,"
echo "and the /spring-feature and /spring-audit commands load in THIS repo."
echo
echo "Verify:"
echo "  - /plugin   should show spring-boot-team enabled (this project only)"
echo "  - /agents   should list the spring-* agents (six pipeline roles + spring-preflight)"
echo "  - ~/.claude was NOT modified for activation."
echo
echo "Note: integration tests use Testcontainers, which needs a running container engine"
echo "(Docker, Podman, nerdctl, or Finch). Stage 0 (spring-preflight) detects it and STARTS"
echo "it if it's installed but down (e.g. 'podman machine start'). Only a not-installed engine blocks."
