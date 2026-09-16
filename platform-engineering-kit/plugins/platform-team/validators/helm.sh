#!/usr/bin/env bash
#
# helm.sh — validate every Helm chart in scope.
#
# A chart driven by required values cannot be rendered without them, so this follows Helm's own
# convention: if a chart ships ci/*-values.yaml, each is rendered with `helm template`. Otherwise
# the chart is linted, which renders it with its defaults.
#
# A chart that legitimately refuses to render standalone (guards on required input) should either
# ship a ci/ values file or be listed in HELM_SKIP_CHARTS — never left to fail silently.
#
# Usage: validators/helm.sh [SCOPE]
#   HELM_SKIP_CHARTS   comma-separated chart directories to skip
#
# Exit: 0 all valid, 1 any failed.

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/_lib.sh"

SCOPE="${1:-.}"
command -v helm >/dev/null 2>&1 || { skip helm "helm not installed"; exit 0; }

found=0
while IFS= read -r cf; do
  [[ -z "${cf}" ]] && continue
  chart="$(dirname "${cf}")"
  case ",${HELM_SKIP_CHARTS:-}," in
    *",${chart},"*) skip helm "${chart} (HELM_SKIP_CHARTS)"; continue ;;
  esac
  found=1
  ci=()
  while IFS= read -r v; do [[ -n "${v}" ]] && ci+=("${v}"); done \
    < <(find "${chart}/ci" -maxdepth 1 -name '*-values.yaml' 2>/dev/null | sort)

  if [[ "${#ci[@]}" -gt 0 ]]; then
    for v in "${ci[@]}"; do
      out="$(helm template "$(basename "${chart}")" "${chart}" -f "${v}" 2>&1 >/dev/null)"
      report helm "${chart} [$(basename "${v}")]" "$?" "${out}"
    done
  else
    out="$(helm lint "${chart}" 2>&1)"
    report helm "${chart}" "$?" "${out}"
  fi
done < <(find "${SCOPE}" -type f -name Chart.yaml -not -path '*/charts/*/charts/*' \
           -not -path '*/.git/*' 2>/dev/null | sed 's|^\./||' | sort)

[[ "${found}" -eq 0 ]] && { skip helm "no Chart.yaml under ${SCOPE}"; exit 0; }
summary "helm"
