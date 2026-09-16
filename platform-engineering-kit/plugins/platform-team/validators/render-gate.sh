#!/usr/bin/env bash
#
# render-gate.sh — the deterministic gate: run every validator the repository needs, once.
#
# Composes the per-technology validators. With no explicit list it reads the technologies
# recorded by the initialization step in .platform-eng/config.md; failing that it detects them
# from the tree. Output is one PASS/FAIL/SKIP line per target plus the verbatim error on failure
# — small enough to read whole, so nothing downstream needs to re-render anything by hand.
#
# A green run means everything BUILDS. It asserts nothing about semantic correctness; that is
# what the audit lenses are for.
#
# Usage:
#   validators/render-gate.sh [SCOPE]
#   validators/render-gate.sh --only yaml,kustomize [SCOPE]
#   validators/render-gate.sh --changed <git-ref> [SCOPE]
#   validators/render-gate.sh --list
#
# Exit: 0 = everything passed, 1 = at least one FAILED, 2 = usage or environment error.

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# A validator is either FILE-scoped — it judges each file on its own, so narrowing it to the
# directories a branch touched loses nothing — or BUILD-scoped, where one changed file can
# break a target that lives somewhere else entirely (an overlay referencing a changed base, a
# chart referencing a changed sub-chart). Build-scoped validators therefore ignore --changed
# and run over the whole scope: a green that only proves the changed directory still renders
# is a green this gate has not earned.
FILE_SCOPED="yaml schema shell"
BUILD_SCOPED="kustomize helm terraform"
ALL="${FILE_SCOPED} ${BUILD_SCOPED}"

ONLY=""; CHANGED=""; SCOPE="."

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --list)    printf '%s\n' ${ALL}; exit 0 ;;
    --only)    ONLY="${2:?--only needs a comma-separated list}"; shift 2 ;;
    --changed) CHANGED="${2:?--changed needs a git ref}"; shift 2 ;;
    *)         SCOPE="${1%/}"; shift ;;
  esac
done

# Detect the technologies present under a scope. Used for the no-config path and to decide
# whether a validator the config does not name (shell, terraform) still has work to do.
has_file() {
  find "${SCOPE}" \( -name .git -o -name node_modules \) -prune -o \
       -type f \( "$@" \) -print 2>/dev/null | head -n 1 | grep -q .
}

# Which validators to run: explicit flag, else the recorded configuration, else detection.
if [[ -n "${ONLY}" ]]; then
  SELECTED="${ONLY//,/ }"
elif [[ -f .platform-eng/config.md ]]; then
  # The Stack section records technologies, not validators: it names kustomize, helm or
  # terraform, but never yaml, schema or shell — those apply to every repository that has the
  # files, so they are added here rather than left to a stack line that will never carry them.
  SELECTED="$(sed -n '/^## Stack/,/^## /p' .platform-eng/config.md \
                | sed -n 's/^- \([a-z]*\).*/\1/p' | tr '\n' ' ')"
  SELECTED="yaml schema ${SELECTED}"
  has_file -name '*.sh' -o -name '*.bash' && SELECTED="${SELECTED} shell"
  has_file -name '*.tf' && case " ${SELECTED} " in *" terraform "*) ;; *) SELECTED="${SELECTED} terraform" ;; esac
else
  SELECTED="yaml schema"
  has_file -name kustomization.yaml && SELECTED="${SELECTED} kustomize"
  has_file -name Chart.yaml         && SELECTED="${SELECTED} helm"
  has_file -name '*.tf'             && SELECTED="${SELECTED} terraform"
  has_file -name '*.sh' -o -name '*.bash' && SELECTED="${SELECTED} shell"
fi

# --changed narrows the FILE-scoped validators to the directories the branch actually touched.
# A ref that git cannot resolve is an environment error, not an empty diff: exit 2 rather than
# report a gate nothing ran through as passed.
DIRS=""
if [[ -n "${CHANGED}" ]]; then
  if ! git rev-parse --verify --quiet "${CHANGED}^{commit}" >/dev/null; then
    echo "render-gate: cannot resolve git ref '${CHANGED}'" >&2
    exit 2
  fi
  DIRS="$(git diff --name-only "${CHANGED}"...HEAD | sed 's|/[^/]*$||;s|^[^/]*$|.|' | sort -u)"
  if [[ -z "${DIRS}" ]]; then
    echo "No changes against ${CHANGED}."; exit 0
  fi
fi

RC=0
run_one() {
  local v="$1" sc="$2" script="${SCRIPT_DIR}/$1.sh"
  [[ -x "${script}" ]] || { echo "SKIP  ${v} — no validator shipped"; return 0; }
  echo "--- ${v} : ${sc} ---"
  "${script}" "${sc}" || RC=1
}

if [[ -n "${CHANGED}" ]]; then WHERE="changed vs ${CHANGED}"; else WHERE="${SCOPE}"; fi
echo "=== render gate — ${SELECTED// /, } — scope: ${WHERE} ==="
[[ -n "${CHANGED}" ]] && \
  echo "    build-scoped validators (${BUILD_SCOPED// /, }) run over ${SCOPE} regardless: a changed base breaks overlays outside the diff"

for v in ${SELECTED}; do
  # A technology with no matching validator (argocd, openshift, kubernetes) is checked by
  # its audit lenses, not by a render step.
  case " ${ALL} " in *" ${v} "*) ;; *) continue ;; esac
  if [[ -n "${CHANGED}" ]] && [[ " ${FILE_SCOPED} " == *" ${v} "* ]]; then
    while IFS= read -r d; do
      [[ -n "${d}" && -d "${d}" ]] && run_one "${v}" "${d}"
    done <<< "${DIRS}"
  else
    run_one "${v}" "${SCOPE}"
  fi
done

if [[ "${RC}" -ne 0 ]]; then
  echo "=== GATE FAILED — do not merge until every target renders ==="
else
  echo "=== GATE PASSED ==="
fi
exit "${RC}"
