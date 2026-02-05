#!/bin/sh
# Re-exec with bash if not already in bash (uses pipefail).
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

# Practice environment prep for Killer Shell CKS Simulator - Question 1 (Contexts).
# Seeds kubeconfig with three contexts and the restricted@infra-prod cert.

COURSE_DIR="/opt/course/1"
EXPECTED_DIR="${COURSE_DIR}/expected"
ROOT_KUBE_DIR="/root/.kube"
ROOT_KUBECONFIG="${ROOT_KUBE_DIR}/config"

require_root() {
  if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "Please run as root (or with sudo)." >&2
    exit 1
  fi
}

b64_noline() { base64 | tr -d '\r\n'; }

write_restricted_cert() {
  mkdir -p "${EXPECTED_DIR}"
  cat > "${EXPECTED_DIR}/restricted-cert.pem" <<'EOF'
-----BEGIN CERTIFICATE-----
MIIDHzCCAgegAwIBAgIQN5Qe/Rj/PhaqckEI23LPnjANBgkqhkiG9w0BAQsFADAV
MRMwEQYDVQQDEwprdWJlcm5ldGVzMB4XDTIwMDkyNjIwNTUwNFoXDTIxMDkyNjIw
NTUwNFowKjETMBEGA1UEChMKcmVzdHJpY3RlZDETMBEGA1UEAxMKcmVzdHJpY3Rl
ZDCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAL/Jaf/QQdijyJTWIDij
qa5p4oAh+xDBX3jR9R0G5DkmPU/FgXjxej3rTwHJbuxg7qjTuqQbf9Fb2AHcVtwH
gUjC12ODUDE+nVtap+hCe8OLHZwH7BGFWWscgInZOZW2IATK/YdqyQL5OKpQpFkx
iAknVZmPa2DTZ8FoyRESboFSTZj6y+JVA7ot0pM09jnxswstal9GZLeqioqfFGY6
YBO/Dg4DDsbKhqfUwJVT6Ur3ELsktZIMTRS5By4Xz18798eBiFAHvgJGq1TTwuPM
EhBfwYwgYbalL8DSHeFrelLBKgciwUKjr1lolnnuc1vhkX1peV1J3xrf6o2KkyMc
lY0CAwEAAaNWMFQwDgYDVR0PAQH/BAQDAgWgMBMGA1UdJQQMMAoGCCsGAQUFBwMC
MAwGA1UdEwEB/wQCMAAwHwYDVR0jBBgwFoAUPrspZIWR7YMN8vT5DF3s/LvpxPQw
DQYJKoZIhvcNAQELBQADggEBAIDq0Zt77gXI1s+uW46zBw4mIWgAlBLl2QqCuwmV
kd86eH5bD0FCtWlb6vGdcKPdFccHh8Z6z2LjjLu6UoiGUdIJaALhbYNJiXXi/7cf
M7sqNOxpxQ5X5hyvOBYD1W7d/EzPHV/lcbXPUDYFHNqBYs842LWSTlPQioDpupXp
FFUQPxsenNXDa4TbmaRvnK2jka0yXcqdiXuIteZZovp/IgNkfmx2Ld4/Q+Xlnscf
CFtWbjRa/0W/3EW/ghQ7xtC7bgcOHJesoiTZPCZ+dfKuUfH6d1qxgj6Jwt0HtyEf
QTQSc66BdMLnw5DMObs4lXDo2YE6LvMrySdXm/S7img5YzU=
-----END CERTIFICATE-----
EOF
}

seed_kubeconfig() {
  mkdir -p "${ROOT_KUBE_DIR}"
  local ca_b64 admin_cert_b64 admin_key_b64 gianna_cert_b64 gianna_key_b64 restricted_cert_b64 restricted_key_b64
  ca_b64=$(printf 'FAKE-CA\n' | b64_noline)
  admin_cert_b64=$(printf 'ADMIN-CERT\n' | b64_noline)
  admin_key_b64=$(printf 'ADMIN-KEY\n' | b64_noline)
  gianna_cert_b64=$(printf 'GIANNA-CERT\n' | b64_noline)
  gianna_key_b64=$(printf 'GIANNA-KEY\n' | b64_noline)
  restricted_cert_b64=$(b64_noline < "${EXPECTED_DIR}/restricted-cert.pem")
  restricted_key_b64=$(printf 'RESTRICTED-KEY\n' | b64_noline)

  cat > "${ROOT_KUBECONFIG}" <<EOF
apiVersion: v1
clusters:
- cluster:
    certificate-authority-data: ${ca_b64}
    server: https://infra-prod.example:6443
  name: infra-prod
- cluster:
    certificate-authority-data: ${ca_b64}
    server: https://kubernetes.example:6443
  name: kubernetes
contexts:
- context:
    cluster: infra-prod
    user: gianna@infra-prod
  name: gianna@infra-prod
- context:
    cluster: kubernetes
    user: kubernetes-admin@kubernetes
  name: kubernetes-admin@kubernetes
- context:
    cluster: infra-prod
    user: restricted@infra-prod
  name: restricted@infra-prod
current-context: kubernetes-admin@kubernetes
kind: Config
preferences: {}
users:
- name: gianna@infra-prod
  user:
    client-certificate-data: ${gianna_cert_b64}
    client-key-data: ${gianna_key_b64}
- name: kubernetes-admin@kubernetes
  user:
    client-certificate-data: ${admin_cert_b64}
    client-key-data: ${admin_key_b64}
- name: restricted@infra-prod
  user:
    client-certificate-data: ${restricted_cert_b64}
    client-key-data: ${restricted_key_b64}
EOF
  chmod 600 "${ROOT_KUBECONFIG}"
}

maybe_copy_to_candidate() {
  if id candidate >/dev/null 2>&1; then
    local target_home="/home/candidate"
    local target_dir="${target_home}/.kube"
    mkdir -p "${target_dir}"
    cp "${ROOT_KUBECONFIG}" "${target_dir}/config"
    chown -R candidate:candidate "${target_dir}"
  fi
}

reset_outputs() {
  mkdir -p "${COURSE_DIR}"
  rm -f "${COURSE_DIR}/contexts" "${COURSE_DIR}/cert"
}

main() {
  require_root
  reset_outputs
  write_restricted_cert
  seed_kubeconfig
  maybe_copy_to_candidate
  cat <<'EOF'
[Q1 prep complete]
- kubeconfig seeded with contexts: gianna@infra-prod, kubernetes-admin@kubernetes, restricted@infra-prod
- expected cert at /opt/course/1/expected/restricted-cert.pem
- output targets cleared: /opt/course/1/contexts and /opt/course/1/cert
Tip: export KUBECONFIG=/root/.kube/config (or /home/candidate/.kube/config) before practicing.
EOF
}

main "$@"