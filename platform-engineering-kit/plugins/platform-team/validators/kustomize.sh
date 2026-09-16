#!/usr/bin/env bash
#
# kustomize.sh — render every Kustomize target in scope the way the CD tool will.
#
# A target is any directory holding a kustomization.yaml. Failure means the overlay does not
# build: a missing resource, a patch with no target, a dangling reference, invalid YAML.
#
# Usage: validators/kustomize.sh [SCOPE]      Exit: 0 all built, 1 any failed.

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/_lib.sh"

SCOPE="${1:-.}"

if command -v kustomize >/dev/null 2>&1; then RENDER=(kustomize build); NAME="kustomize build"
elif command -v oc >/dev/null 2>&1; then RENDER=(oc kustomize); NAME="oc kustomize"
elif command -v kubectl >/dev/null 2>&1; then RENDER=(kubectl kustomize); NAME="kubectl kustomize"
else skip kustomize "no kustomize, oc or kubectl — cannot render"; exit 0; fi

found=0
while IFS= read -r kf; do
  [[ -z "${kf}" ]] && continue
  found=1
  dir="$(dirname "${kf}")"
  out="$("${RENDER[@]}" "${dir}" 2>&1 >/dev/null)"
  report kustomize "${dir}" "$?" "${out}"
done < <(find "${SCOPE}" -type f -name kustomization.yaml -not -path '*/.git/*' 2>/dev/null \
           | sed 's|^\./||' | sort)

[[ "${found}" -eq 0 ]] && { skip kustomize "no kustomization.yaml under ${SCOPE}"; exit 0; }
summary "kustomize (${NAME})"
