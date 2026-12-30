#!/bin/bash
# Installs this checkout in a disposable systemd container, runs it again to
# prove idempotence, and checks the result.
#   tests/e2e.sh debian:13 [-e openclaw_sandbox_backend=docker ...]
# shellcheck disable=SC2016  # expressions are meant for the shell in the container
set -euo pipefail
cd "$(dirname "$0")/.."

image=${1:?usage: tests/e2e.sh IMAGE [ansible args]}; shift
name="openclaw-e2e-${image//[^a-z0-9]/-}"
args=(-e openclaw_upgrade_packages=false "$@")

in_container() { docker exec "$name" bash -c 'umask 022; exec "$@"' _ "$@"; }
as_admin() { in_container sudo -iu admin "$@"; }
cleanup() { [ -n "${KEEP:-}" ] || docker rm -fv "$name" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker build -q --build-arg "IMAGE=$image" -t "$name" tests >/dev/null
docker rm -fv "$name" >/dev/null 2>&1 || true
docker run -d --name "$name" --privileged --cgroupns=private \
    --tmpfs /run --tmpfs /tmp:exec -v /home -v /var/lib/docker -v /var/lib/containerd "$name" >/dev/null
docker exec "$name" bash -c 'systemctl is-system-running --wait || true'

git archive --format=tar HEAD | docker exec -i "$name" bash -c \
    'umask 022; mkdir /src && cd /src && tar x && apt-get install -y -qq git >/dev/null \
     && git init -q -b main && git add -A && git -c user.name=ci -c user.email=ci@localhost commit -qm ci \
     && chown -R admin /src'

echo "== First run (install.sh as a sudo user)"
as_admin env OPENCLAW_ANSIBLE_REPO=/src OPENCLAW_ANSIBLE_REF=main bash /src/install.sh "${args[@]}"

echo "== Second run must change nothing"
as_admin bash -c 'export PATH=$HOME/.local/bin:$PATH; exec /src/run-playbook.sh "$@"' _ "${args[@]}" | tee /tmp/"$name".log
grep -qE 'changed=0 .*failed=0' /tmp/"$name".log || { echo "Not idempotent" >&2; exit 1; }

echo "== Checks"
in_container /usr/local/sbin/openclaw-healthcheck
in_container bash -c '[ "$(stat -c %a /etc/openclaw)" = 700 ]'
in_container systemctl start openclaw-backup.service
# Same restrictions the gateway puts on a sandbox
backend=podman; [[ "$*" != *backend=docker* ]] || backend=docker
in_container sudo -iu openclaw "$backend" run --rm --network none --read-only --cap-drop ALL \
    --user 1000:1000 openclaw-sandbox:trixie-slim id
echo "PASS $image"
