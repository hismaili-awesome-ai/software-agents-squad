#!/usr/bin/env bash
#
# shell.sh — parse and lint every shell script in scope.
#
# bash -n catches syntax errors; shellcheck catches the semantic traps (unquoted expansions,
# unhandled failures). Paths the host repo ignores are skipped: they never ship.
#
# Usage: validators/shell.sh [SCOPE]
#   SHELLCHECK_SEVERITY   default: warning
#
# Exit: 0 all clean, 1 any failed.

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/_lib.sh"

SCOPE="${1:-.}"
SEV="${SHELLCHECK_SEVERITY:-warning}"
HAVE_SC=0; command -v shellcheck >/dev/null 2>&1 && HAVE_SC=1
[[ "${HAVE_SC}" -eq 0 ]] && skip shellcheck "shellcheck not installed — syntax check only"

found=0
while IFS= read -r f; do
  [[ -z "${f}" ]] && continue
  found=1
  out="$(bash -n "${f}" 2>&1)"
  report syntax "${f}" "$?" "${out}"
  if [[ "${HAVE_SC}" -eq 1 ]]; then
    out="$(shellcheck -S "${SEV}" "${f}" 2>&1)"
    report shellcheck "${f}" "$?" "${out}"
  fi
done < <(find "${SCOPE}" -type f \( -name '*.sh' -o -name '*.bash' -o -path '*/githooks/*' \) \
           -not -path '*/.git/*' 2>/dev/null | sed 's|^\./||' | sort | while IFS= read -r f; do
             git check-ignore -q "${f}" 2>/dev/null || printf '%s\n' "${f}"
           done)

[[ "${found}" -eq 0 ]] && { skip shell "no shell scripts under ${SCOPE}"; exit 0; }
summary "shell"
