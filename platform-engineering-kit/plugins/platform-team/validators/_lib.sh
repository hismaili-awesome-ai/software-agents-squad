#!/usr/bin/env bash
# Shared reporting for the validators. Source, do not execute.
#
# Each validator prints one line per target and exits 0 (all passed) or 1 (any failed),
# so render-gate.sh can compose them without parsing prose.

VAL_PASS=0
VAL_FAIL=0
VAL_FAILED=()

# report <class> <label> <exit-code> <output>
report() {
  local class="$1" label="$2" code="$3" out="$4"
  if [[ "${code}" -eq 0 ]]; then
    printf 'PASS  %-10s %s\n' "${class}" "${label}"
    VAL_PASS=$((VAL_PASS + 1))
  else
    printf 'FAIL  %-10s %s\n' "${class}" "${label}"
    [[ -n "${out}" ]] && printf '%s\n' "${out}" | sed 's/^/        /'
    VAL_FAIL=$((VAL_FAIL + 1))
    VAL_FAILED+=("${class} ${label}")
  fi
}

# skip <class> <reason> — a check that could not run is not a pass; say so.
skip() { printf 'SKIP  %-10s %s\n' "$1" "$2"; }

summary() {
  printf '=== %s: %d passed, %d failed ===\n' "$1" "${VAL_PASS}" "${VAL_FAIL}"
  if [[ "${VAL_FAIL}" -gt 0 ]]; then
    printf '  %s\n' "${VAL_FAILED[@]}"
    return 1
  fi
  return 0
}

# Emit every YAML file under a scope, skipping paths the host repo ignores.
yaml_files() {
  local scope="${1:-.}"
  find "${scope}" -type f \( -name '*.yaml' -o -name '*.yml' \) -not -path '*/.git/*' 2>/dev/null \
    | sed 's|^\./||' | sort | while IFS= read -r f; do
        git check-ignore -q "${f}" 2>/dev/null || printf '%s\n' "${f}"
      done
}

# Helm chart templates carry Go template syntax and are not standalone manifests;
# they are validated through `helm template`, not against schemas.
drop_chart_templates() {
  while IFS= read -r f; do
    [[ -z "${f}" ]] && continue
    case "${f}" in
      */templates/*|templates/*)
        chart_dir="${f%%/templates/*}"
        [[ -f "${chart_dir}/Chart.yaml" ]] && continue
        ;;
    esac
    printf '%s\n' "${f}"
  done
}
