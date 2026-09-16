#!/usr/bin/env bash
#
# Enables the platform-team plugin in THIS repository only: registers the local
# marketplace and writes project-local .claude/settings.local.json, touching nothing
# under ~/.claude. Idempotent.
#
# Usage:  bash platform-engineering-kit/install-local.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SETTINGS_DIR="$REPO_ROOT/.claude"
SETTINGS_FILE="$SETTINGS_DIR/settings.local.json"
MARKETPLACE="software-factory"
PLUGIN_REF="platform-team@${MARKETPLACE}"

cd "$REPO_ROOT"

echo "==> platform-engineering-kit local install"
echo "    repo root:     $REPO_ROOT"
echo "    settings file: $SETTINGS_FILE  (project scope only)"
echo

if ! command -v claude >/dev/null 2>&1; then
  echo "!! 'claude' CLI not found on PATH. Install Claude Code, then re-run." >&2
  echo "   You can also install manually — see platform-engineering-kit/README.md." >&2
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
# Note deliberately what is NOT here: no blanket allow for `kubectl apply`, `helm
# install/upgrade`, or `terraform apply`/`destroy` — those stay subject to per-call
# approval on top of the agent-level guardrails (see docs/DESIGN.md).
TMP="$(mktemp)"
jq \
  --arg plugin "$PLUGIN_REF" \
  '
  .enabledPlugins = ((.enabledPlugins // {}) + { ($plugin): true })
  | .permissions = (.permissions // {})
  | .permissions.allow = ((.permissions.allow // []) + [
      "Bash(command -v:*)",
      "Bash(:*render-gate.sh:*)",
      "Bash(:*validators/:*)",
      "Bash(kubectl api-resources:*)",
      "Bash(kubectl config current-context)",
      "Bash(kubectl cluster-info:*)",
      "Bash(kubectl get ns:*)",
      "Bash(kubectl get crd:*)",
      "Bash(oc version:*)",
      "Bash(helm lint:*)",
      "Bash(helm template:*)",
      "Bash(kustomize build:*)",
      "Bash(terraform:*)",
      "Bash(conftest test:*)",
      "Bash(kubeconform:*)",
      "Bash(kubeval:*)",
      "Bash(kube-score:*)",
      "Bash(kubeaudit:*)",
      "Bash(trivy:*)",
      "Bash(istioctl:*)",
      "WebFetch(domain:kubernetes.io)",
      "WebFetch(domain:istio.io)",
      "WebFetch(domain:docs.redhat.com)",
      "WebFetch(domain:docs.openshift.com)",
      "WebFetch(domain:developer.hashicorp.com)",
      "WebFetch(domain:registry.terraform.io)",
      "WebFetch(domain:argo-cd.readthedocs.io)",
      "WebFetch(domain:fluxcd.io)",
      "WebFetch(domain:helm.sh)",
      "WebFetch(domain:cisecurity.org)",
      "WebFetch(domain:openpolicyagent.org)",
      "WebFetch(domain:owasp.org)"
    ] | unique)
  ' "$SETTINGS_FILE" > "$TMP"
mv "$TMP" "$SETTINGS_FILE"

echo "==> Enabled $PLUGIN_REF and added project-local, read-only/static permissions."
echo
echo "Done. Restart Claude Code (or run /plugin) so the plugin, its agents,"
echo "and the /platform-feature and /platform-audit commands load in THIS repo."
echo
echo "Verify:"
echo "  - /plugin   should show platform-team enabled (this project only)"
echo "  - /agents   should list the platform-* agents (Preflight, Specifier, Architect,"
echo "              SME, Implementer, QA, Auditor, Triage)"
echo "  - ~/.claude was NOT modified for activation."
echo
echo "Note: this plugin never runs 'kubectl apply'/'helm install'/'terraform apply' on your"
echo "behalf without a live-verification safety gate (Kubernetes) or a hard 'never, plan"
echo "only' rule (Terraform) — see docs/DESIGN.md for the full safety-boundary reasoning."
