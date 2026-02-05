#!/bin/sh
# Re-exec with bash if not already in bash (needed for pipefail and arrays).
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

# Practice environment prep for Killer Shell CKS Simulator - Question 2 (Image Vulnerability Scanning).
# Seeds the expected answers, installs trivy if missing, and clears learner output.

COURSE_DIR="/opt/course/2"
EXPECTED_DIR="${COURSE_DIR}/expected"
OUTPUT_FILE="${COURSE_DIR}/good-images"
IMAGES_LIST="${COURSE_DIR}/images.txt"

require_root() {
  if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "Please run as root (or with sudo)." >&2
    exit 1
  fi
}

write_images_list() {
  mkdir -p "${COURSE_DIR}"
  cat > "${IMAGES_LIST}" <<'EOF'
nginx:1.16.1-alpine
k8s.gcr.io/kube-apiserver:v1.18.0
k8s.gcr.io/kube-controller-manager:v1.18.0
docker.io/weaveworks/weave-kube:2.7.0
EOF
}

write_expected() {
  mkdir -p "${EXPECTED_DIR}"
  cat > "${EXPECTED_DIR}/good-images" <<'EOF'
docker.io/weaveworks/weave-kube:2.7.0
EOF
}

reset_outputs() {
  mkdir -p "${COURSE_DIR}"
  : > "${OUTPUT_FILE}"
}

ensure_trivy() {
  if command -v trivy >/dev/null 2>&1; then
    echo "[Q2 prep] trivy already present at $(command -v trivy)"
    return
  fi
  local version os arch asset tmpdir
  version="${TRIVY_VERSION:-0.55.2}"
  os="Linux"
  case "$(uname -m)" in
    x86_64|amd64) arch="64bit" ;;
    aarch64|arm64) arch="ARM64" ;;
    armv7*|armv6*) arch="ARM" ;;
    *) arch="64bit" ;;
  esac
  asset="trivy_${version}_${os}-${arch}.tar.gz"
  tmpdir="$(mktemp -d)"
  trap 'rm -rf "${tmpdir}"' EXIT
  echo "[Q2 prep] Installing trivy ${version} (${arch})..."
  if ! curl -fsSL -o "${tmpdir}/${asset}" "https://github.com/aquasecurity/trivy/releases/download/v${version}/${asset}"; then
    echo "[Q2 prep] Failed to download trivy release asset ${asset}" >&2
    exit 1
  fi
  tar -xzf "${tmpdir}/${asset}" -C "${tmpdir}" trivy
  install -m 0755 "${tmpdir}/trivy" /usr/local/bin/trivy
  echo "[Q2 prep] trivy installed to /usr/local/bin/trivy"
}

main() {
  require_root
  ensure_trivy
  write_images_list
  write_expected
  reset_outputs
  cat <<'EOF'
[Q2 prep complete]
- trivy ensured in PATH
- Image list written to /opt/course/2/images.txt
- Expected answer stored at /opt/course/2/expected/good-images
- Output target cleared: /opt/course/2/good-images
Tip: run trivy on each image and list those without CVE-2020-10878 or CVE-2020-1967.
EOF
}

main "$@"