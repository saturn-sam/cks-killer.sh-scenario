#!/bin/sh
# Re-exec with bash if not already in bash (mapfile, pipefail).
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

# Evaluation script for Killer Shell CKS Simulator - Question 2.
# Verifies /opt/course/2/good-images against expected list.

COURSE_DIR="/opt/course/2"
OUTPUT_FILE="${COURSE_DIR}/good-images"
EXPECTED_FILE="${COURSE_DIR}/expected/good-images"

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

normalize() {
  sed 's@^docker.io/@@' | sed 's@^index.docker.io/@@'
}

load_expected() {
  require_file "${EXPECTED_FILE}" "expected list" || return 1
  mapfile -t expected < <(normalize < "${EXPECTED_FILE}" | sed '/^[[:space:]]*$/d')
  printf "%s\n" "${expected[@]}"
}

load_output() {
  require_file "${OUTPUT_FILE}" "candidate output" || return 1
  mapfile -t output < <(normalize < "${OUTPUT_FILE}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sed '/^[[:space:]]*$/d')
  printf "%s\n" "${output[@]}"
}

check_good_images() {
  local expected_set output_set
  expected_set=$(load_expected | sort -u)
  output_set=$(load_output | sort -u)
  if [ "${expected_set}" = "${output_set}" ]; then
    echo "[PASS] good-images matches expected content"
  else
    echo "[FAIL] good-images content mismatch"
    echo "Expected:"; echo "${expected_set}"
    echo "Found:"; echo "${output_set}"
    failures=$((failures+1))
  fi
}

main() {
  check_good_images
  if [ ${failures} -gt 0 ]; then
    echo "[RESULT] ${failures} check(s) failed."
    exit 1
  fi
  echo "[RESULT] All checks passed."
}

main "$@"