#!/bin/sh
# Re-exec with bash if not already in bash (uses pipefail, arrays).
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

# Practice environment prep for Killer Shell CKS Simulator - Question 3 (Manual Static Security Analysis).
# Creates sample manifests/Dockerfiles under /opt/course/3/files and seeds expected answers.

COURSE_DIR="/opt/course/3"
FILES_DIR="${COURSE_DIR}/files"
EXPECTED_DIR="${COURSE_DIR}/expected"
OUTPUT_FILE="${COURSE_DIR}/security-issues"

require_root() {
  if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "Please run as root (or with sudo)." >&2
    exit 1
  fi
}

ensure_dirs() {
  mkdir -p "${FILES_DIR}" "${EXPECTED_DIR}"
}

write_sample_files() {
  cat > "${FILES_DIR}/Dockerfile-mysql" <<'EOF'
FROM ubuntu

# Add MySQL configuration
COPY my.cnf /etc/mysql/conf.d/my.cnf
COPY mysqld_charset.cnf /etc/mysql/conf.d/mysqld_charset.cnf

# Configure credentials (BAD: secret baked into layer)
COPY secret-token .
RUN mysql --user=root --password="$(cat secret-token)" -e "CREATE DATABASE appdb;"
RUN rm secret-token

CMD ["mysqld"]
EOF

  cat > "${FILES_DIR}/deployment-redis.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: redis
spec:
  replicas: 1
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      containers:
      - name: redis
        image: redis:6.2
        env:
        - name: REDIS_PASSWORD   # BAD: hard-coded credential
          value: "supersecret123"
        ports:
        - containerPort: 6379
EOF

  cat > "${FILES_DIR}/statefulset-nginx.yaml" <<'EOF'
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: web
spec:
  serviceName: "nginx"
  replicas: 1
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:1.21
        env:
        - name: Username
          value: Administrator     # BAD: plain credentials
        - name: Password
          value: MyDiReCtP@sSw0rd  # BAD: plain credentials
        ports:
        - containerPort: 80
EOF

  # A file without issues for control
  cat > "${FILES_DIR}/pod-nginx.yaml" <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: clean-nginx
spec:
  containers:
  - name: nginx
    image: nginx:1.21
EOF
}

write_expected() {
  cat > "${EXPECTED_DIR}/security-issues" <<'EOF'
Dockerfile-mysql
deployment-redis.yaml
statefulset-nginx.yaml
EOF
}

reset_outputs() {
  : > "${OUTPUT_FILE}"
}

main() {
  require_root
  ensure_dirs
  write_sample_files
  write_expected
  reset_outputs
  cat <<'EOF'
[Q3 prep complete]
- Sample files placed in /opt/course/3/files
- Expected answer stored at /opt/course/3/expected/security-issues
- Output target cleared: /opt/course/3/security-issues
Task: list filenames that expose credentials (ignore root/non-root).
EOF
}

main "$@"
