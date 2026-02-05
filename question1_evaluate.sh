#!/bin/sh
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

# Evaluation script for Killer Shell CKS Simulator - Question 1.
# Checks /opt/course/1/contexts and /opt/course/1/cert.

COURSE_DIR="/opt/course/1"
CONTEXT_FILE="${COURSE_DIR}/contexts"
CERT_FILE="${COURSE_DIR}/cert"
EXPECTED_CERT="${COURSE_DIR}/expected/restricted-cert.pem"

DEFAULT_KUBECONFIG="/root/.kube/config"
CANDIDATE_KUBECONFIG="/home/candidate/.kube/config"

failures=0

pick_kubeconfig() {
  if [ -n "${KUBECONFIG:-}" ]; then return; fi
  if [ -f "${DEFAULT_KUBECONFIG}" ]; then
    export KUBECONFIG="${DEFAULT_KUBECONFIG}"
  elif [ -f "${CANDIDATE_KUBECONFIG}" ]; then
    export KUBECONFIG="${CANDIDATE_KUBECONFIG}"
  else
    echo "Kubeconfig not found. Set $KUBECONFIG." >&2
    exit 1
  fi
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

normalize_cert() { tr -d '\r' | sed '/^$/d'; }

check_contexts() {
  if [ ! -s "${CONTEXT_FILE}" ]; then
    echo "[FAIL] ${CONTEXT_FILE} missing or empty"
    failures=$((failures+1))
    return
  fi
  expected=$(kubectl config get-contexts -o name | sort -u)
  user=$(sort -u "${CONTEXT_FILE}")
  if [ -z "${expected}" ]; then
    echo "[FAIL] No contexts found in kubeconfig (${KUBECONFIG})"
    failures=$((failures+1))
    return
  fi
  if [ "${expected}" != "${user}" ]; then
    echo "[FAIL] Context list mismatch"
    echo "Expected:"; echo "${expected}"
    echo "Found:"; echo "${user}"
    failures=$((failures+1))
  else
    echo "[PASS] Contexts file matches kubeconfig"
  fi
}

check_certificate() {
  if [ ! -s "${CERT_FILE}" ]; then
    echo "[FAIL] ${CERT_FILE} missing or empty"
    failures=$((failures+1))
    return
  fi
  if [ ! -f "${EXPECTED_CERT}" ]; then
    echo "[FAIL] Expected certificate ${EXPECTED_CERT} is missing; run prep script first."
    failures=$((failures+1))
    return
  fi
  expected_clean=$(normalize_cert < "${EXPECTED_CERT}")
  actual_clean=$(normalize_cert < "${CERT_FILE}")
  if [ "${expected_clean}" != "${actual_clean}" ]; then
    echo "[FAIL] Extracted certificate does not match restricted@infra-prod"
    failures=$((failures+1))
  else
    echo "[PASS] Certificate file matches restricted@infra-prod"
  fi
}

main() {
  require_cmd kubectl
  pick_kubeconfig
  echo "[INFO] Using kubeconfig: ${KUBECONFIG}"
  check_contexts
  check_certificate
  if [ ${failures} -gt 0 ]; then
    echo "[RESULT] ${failures} check(s) failed."
    exit 1
  fi
  echo "[RESULT] All checks passed."
}

main "$@"