#!/usr/bin/env bash
#
# terraform.sh — check every Terraform root and module in scope, without touching a backend.
#
# `terraform fmt -check` is offline and deterministic, so it always runs. `terraform validate`
# needs an initialized directory, and initializing downloads providers — a network write this
# gate has no business performing on its own. So validate runs only where `.terraform/` already
# exists, and reports SKIP everywhere else rather than claiming a configuration checks out when
# nothing checked it.
#
# This gate never runs `plan`, `apply` or `destroy`. Nothing in this plugin does.
#
# Usage: validators/terraform.sh [SCOPE]      Exit: 0 all clean, 1 any failed.

set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/_lib.sh"

SCOPE="${1:-.}"
command -v terraform >/dev/null 2>&1 || { skip terraform "terraform not installed"; exit 0; }

found=0
while IFS= read -r dir; do
  [[ -z "${dir}" ]] && continue
  found=1

  out="$(terraform -chdir="${dir}" fmt -check -diff 2>&1)"
  report tf-fmt "${dir}" "$?" "${out}"

  if [[ -d "${dir}/.terraform" ]]; then
    out="$(terraform -chdir="${dir}" validate -no-color 2>&1)"
    report tf-valid "${dir}" "$?" "${out}"
  else
    skip tf-valid "${dir} — not initialized; run 'terraform -chdir=${dir} init -backend=false' to verify"
  fi
done < <(find "${SCOPE}" -type f -name '*.tf' -not -path '*/.terraform/*' -not -path '*/.git/*' \
           2>/dev/null | sed 's|/[^/]*$||;s|^\./||' | sort -u | while IFS= read -r d; do
             git check-ignore -q "${d}" 2>/dev/null || printf '%s\n' "${d}"
           done)

[[ "${found}" -eq 0 ]] && { skip terraform "no .tf files under ${SCOPE}"; exit 0; }
summary "terraform"
