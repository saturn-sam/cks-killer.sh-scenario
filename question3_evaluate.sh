#!/bin/sh
# Re-exec with bash if not already in bash (uses pipefail, mapfile).
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

# Evaluation script for Killer Shell CKS Simulator - Question 3.
# Validates /opt/course/3/security-issues against expected list.

COURSE_DIR="/opt/course/3"
OUTPUT_FILE="${COURSE_DIR}/security-issues"
EXPECTED_FILE="${COURSE_DIR}/expected/security-issues"

failures=0

require_file() {
  local path="$1" desc="$2"
  if [ ! -f "$path" ]; then
    echo "[FAIL] Missing ${desc}: $path"
    failures=$((failures+1))
    return 1
  fi
  if [ ! -s "$path" ]; then
    echo "[FAIL] ${desc} is empty: $path"
    failures=$((failures+1))
    return 1
  fi
}

load_expected() {
  require_file "${EXPECTED_FILE}" "expected list" || return 1
  mapfile -t expected < <(sed 's/^[[:space:]]*//;s/[[:space:]]*$//' "${EXPECTED_FILE}" | sed '/^$/d')
  printf "%s\n" "${expected[@]}"
}

load_output() {
  require_file "${OUTPUT_FILE}" "candidate output" || return 1
  mapfile -t output < <(sed 's/^[[:space:]]*//;s/[[:space:]]*$//' "${OUTPUT_FILE}" | sed '/^$/d')
  printf "%s\n" "${output[@]}"
}

check_security_issues() {
  local expected_set output_set
  expected_set=$(load_expected | sort -u)
  output_set=$(load_output | sort -u)
  if [ "${expected_set}" = "${output_set}" ]; then
    echo "[PASS] security-issues matches expected filenames"
  else
    echo "[FAIL] security-issues content mismatch"
    echo "Expected:"; echo "${expected_set}"
    echo "Found:"; echo "${output_set}"
    failures=$((failures+1))
  fi
}

main() {
  check_security_issues
  if [ ${failures} -gt 0 ]; then
    echo "[RESULT] ${failures} check(s) failed."
    exit 1
  fi
  echo "[RESULT] All checks passed."
}

main "$@"
