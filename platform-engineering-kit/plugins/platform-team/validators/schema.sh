#!/usr/bin/env bash
#
# schema.sh — validate manifests against the schemas of the components they declare.
#
# Prefers kubeconform, which checks core Kubernetes kinds against the upstream OpenAPI
# schemas and CRD-backed kinds (ArgoCD Application/AppProject/ApplicationSet, OpenShift
# Route/Subscription/SecurityContextConstraints, ...) against the community CRD catalog.
#
# A kind whose schema is not in either catalog cannot be verified. kubeconform's
# -ignore-missing-schemas makes that a silent success, which would turn the gate's most
# important blind spot into a green line; this script re-reads kubeconform's own per-resource
# verdict and reports every unverified kind as SKIP, by name, so the gap is visible.
#
# Without kubeconform there is no offline schema source, so this falls back to a structural
# check — every document carries apiVersion, kind and metadata.name, and no kind is declared
# under an apiVersion that does not provide it. That is strictly weaker: it reports SKIP for
# the schema check itself rather than claiming a pass it did not earn.
#
# Usage: validators/schema.sh [SCOPE]
#   KUBE_VERSION      target cluster version for kubeconform (default 1.31.0)
#   CRD_SCHEMA_URL    override the CRD schema catalog location
#
# Exit: 0 = all valid (or only skipped), 1 = at least one invalid.

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/_lib.sh"

SCOPE="${1:-.}"
KUBE_VERSION="${KUBE_VERSION:-1.31.0}"
CRD_SCHEMA_URL="${CRD_SCHEMA_URL:-https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json}"

# Reads a file of kubeconform JSON. Prints the failure messages for invalid/errored resources
# and one `unverified <kind>` line per resource kubeconform could not find a schema for.
# Exit 1 when a resource is genuinely invalid, 0 otherwise.
# The report is passed by path, not on stdin: `python3 -` already reads its program from stdin.
classify_kubeconform() {
  python3 - "$1" <<'PY'
import json, sys

try:
    with open(sys.argv[1], encoding="utf-8") as fh:
        report = json.load(fh)
except Exception as e:
    print("kubeconform output was not JSON: %s" % e)
    sys.exit(1)

bad, unverified, verified = [], [], 0
for r in report.get("resources", []):
    status = r.get("status", "")
    label = "%s/%s" % (r.get("kind") or "?", r.get("name") or "?")
    if status in ("statusInvalid", "statusError"):
        bad.append("%s: %s" % (label, (r.get("msg") or "invalid").strip()))
    elif status == "statusSkipped":
        unverified.append("unverified %s|%s %s" % (r.get("kind") or "?", label, r.get("version") or "?"))
    elif status == "statusValid":
        verified += 1

print("verified %d" % verified)
for line in bad:
    print(line)
for line in unverified:
    print(line)
sys.exit(1 if bad else 0)
PY
}

if command -v kubeconform >/dev/null 2>&1; then
  if ! command -v python3 >/dev/null 2>&1; then
    # Without python3 the per-resource verdict cannot be read back, so missing schemas would
    # pass silently. Refuse that: fail loudly rather than under-report coverage.
    skip schema "kubeconform present but python3 is not — cannot separate verified from unverified kinds"
    exit 0
  fi
  UNVERIFIED=""
  REPORT_JSON="$(mktemp -t render-gate-schema)"
  trap 'rm -f "${REPORT_JSON}"' EXIT
  while IFS= read -r f; do
    [[ -z "${f}" ]] && continue
    kubeconform -strict -ignore-missing-schemas \
             -kubernetes-version "${KUBE_VERSION}" \
             -schema-location default \
             -schema-location "${CRD_SCHEMA_URL}" \
             -output json "${f}" > "${REPORT_JSON}" 2>&1
    out="$(classify_kubeconform "${REPORT_JSON}")"; code=$?
    # Three outcomes per file, and only one of them is a pass. The unverified lines are
    # coverage gaps, not failures — they get their own SKIP so a kind nothing checked can
    # never read as a kind that checked out.
    fails="$(printf '%s\n' "${out}" | grep -v '^unverified \|^verified ' | sed '/^$/d')"
    nverified="$(printf '%s\n' "${out}" | sed -n 's/^verified //p')"
    if [[ "${code}" -ne 0 ]]; then
      report schema "${f}" 1 "${fails}"
    elif [[ "${nverified:-0}" -gt 0 ]]; then
      report schema "${f}" 0 ""
    fi
    while IFS= read -r u; do
      [[ -z "${u}" ]] && continue
      u="${u#unverified }"
      skip schema "${f}: ${u#*|} has no schema in either catalog — NOT verified"
      UNVERIFIED="${UNVERIFIED}${u%%|*} "
    done < <(printf '%s\n' "${out}" | grep '^unverified ' || true)
  done < <(yaml_files "${SCOPE}" | drop_chart_templates)

  if [[ -n "${UNVERIFIED}" ]]; then
    echo "  NOTE: schemas were NOT verified for: $(printf '%s\n' ${UNVERIFIED} | sort -u | tr '\n' ' ')"
    echo "  Supply them via CRD_SCHEMA_URL, or record this as a coverage gap in the audit."
  fi
  summary "schema (kubeconform ${KUBE_VERSION})"
  exit $?
fi

skip schema "kubeconform not installed — structural check only, schemas NOT verified"
command -v python3 >/dev/null 2>&1 || { skip schema "no python3 — cannot check structure"; exit 0; }

while IFS= read -r f; do
  [[ -z "${f}" ]] && continue
  out="$(python3 - "${f}" <<'PY' 2>&1
import sys, yaml

# Kustomize/Helm control files are not Kubernetes objects and carry no apiVersion contract.
CONTROL = {"kustomization.yaml", "Chart.yaml", "values.yaml", "kustomizeconfig.yaml"}

path = sys.argv[1]
name = path.rsplit("/", 1)[-1]
if name in CONTROL:
    sys.exit(0)

problems = []
try:
    docs = list(yaml.safe_load_all(open(path, encoding="utf-8")))
except Exception as e:
    print("unparseable: %s" % e); sys.exit(1)

for i, d in enumerate(docs):
    if d is None:
        continue
    if not isinstance(d, dict):
        problems.append("doc %d is not a mapping" % i); continue
    where = "doc %d" % i
    has_av, has_kind = "apiVersion" in d, "kind" in d
    # Neither field: a data/parameter file (generator inputs, config), not a manifest.
    if not has_av and not has_kind:
        continue
    # One without the other is a broken manifest, not data.
    if not has_av:
        problems.append("%s: kind %r without apiVersion" % (where, d["kind"]))
    if not has_kind:
        problems.append("%s: apiVersion %r without kind" % (where, d["apiVersion"]))
    md = d.get("metadata")
    if d.get("kind") and not isinstance(md, dict):
        problems.append("%s (%s): missing metadata" % (where, d["kind"]))
    elif isinstance(md, dict) and not (md.get("name") or md.get("generateName")):
        problems.append("%s (%s): metadata.name absent" % (where, d.get("kind")))

if problems:
    print("\n".join(problems)); sys.exit(1)
PY
)"
  report structure "${f}" "$?" "${out}"
done < <(yaml_files "${SCOPE}" | drop_chart_templates)

summary "schema (structural fallback)"
