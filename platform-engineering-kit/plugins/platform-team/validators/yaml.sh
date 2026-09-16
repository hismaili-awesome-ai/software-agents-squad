#!/usr/bin/env bash
#
# yaml.sh — syntax validation for every YAML file in scope.
#
# Uses yamllint when the host provides it (richer: indentation, duplicate keys, line length).
# Falls back to a Python parse, which still catches syntax errors and duplicate keys — the two
# failures that break a deployment. Multi-document files are fully parsed.
#
# Helm chart templates are excluded: they hold Go template syntax and are not YAML until
# rendered, so `helm template` is what validates them.
#
# Usage: validators/yaml.sh [SCOPE]      Exit: 0 all valid, 1 any invalid.

set -uo pipefail
# Runs against the caller's working directory (the host repo); only the lib is
# resolved relative to this script, so the plugin can live anywhere.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/_lib.sh"

SCOPE="${1:-.}"

if command -v yamllint >/dev/null 2>&1; then
  MODE="yamllint"
else
  MODE="python"
  command -v python3 >/dev/null 2>&1 || { skip yaml "no yamllint and no python3 — cannot validate"; exit 0; }
fi

while IFS= read -r f; do
  [[ -z "${f}" ]] && continue
  if [[ "${MODE}" == "yamllint" ]]; then
    out="$(yamllint -f parsable "${f}" 2>&1)"; code=$?
  else
    out="$(python3 - "${f}" <<'PY' 2>&1
import sys, yaml

class Dup(yaml.SafeLoader): pass

def no_dup(loader, node, deep=False):
    seen = set()
    for k, _ in node.value:
        key = loader.construct_object(k, deep=deep)
        if key in seen:
            raise yaml.YAMLError("duplicate key %r at line %d" % (key, k.start_mark.line + 1))
        seen.add(key)
    return yaml.SafeLoader.construct_mapping(loader, node, deep)

Dup.add_constructor(yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG, no_dup)
try:
    list(yaml.load_all(open(sys.argv[1], encoding="utf-8"), Dup))
except Exception as e:
    print(e); sys.exit(1)
PY
)"; code=$?
  fi
  report yaml "${f}" "${code}" "${out}"
done < <(yaml_files "${SCOPE}" | drop_chart_templates)

summary "yaml (${MODE})"
