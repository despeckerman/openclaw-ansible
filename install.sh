#!/bin/bash
# One-command OpenClaw installer for Debian 13 and Ubuntu 24.04 / 26.04.
# Arguments go to ansible-playbook, e.g.:
#   curl -fsSL .../install.sh | bash -s -- -e openclaw_remote_access=tailscale
set -euo pipefail

REPO_URL=${OPENCLAW_ANSIBLE_REPO:-https://github.com/despeckerman/openclaw-ansible.git}
REPO_REF=${OPENCLAW_ANSIBLE_REF:-main}

# In a function so a truncated download runs nothing.
main() {
    local supported="Debian 13, Ubuntu 24.04 and Ubuntu 26.04"
    # shellcheck source=/dev/null
    . /etc/os-release
    case "${ID:-}-${VERSION_ID:-}" in
        debian-13* | ubuntu-24.04 | ubuntu-26.04) ;;
        *) echo "Unsupported system: ${PRETTY_NAME:-unknown}. Supported: $supported." >&2; exit 1 ;;
    esac

    local avail
    avail=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
    if [ "$avail" -lt 10 ]; then
        echo "At least 10 GB of free disk space is needed; $avail GB available." >&2
        exit 1
    fi

    local sudo=()
    if [ "$EUID" -ne 0 ]; then
        command -v sudo >/dev/null || { echo "Run as root, or install sudo first." >&2; exit 1; }
        sudo=(sudo)
    fi

    echo "Installing prerequisites..."
    "${sudo[@]}" apt-get update -qq
    # sudo is needed even as root: Ansible uses it to become the openclaw user.
    "${sudo[@]}" env DEBIAN_FRONTEND=noninteractive \
        apt-get install -y -qq ca-certificates git pipx python3 sudo >/dev/null

    # Distribution packages lag too far behind. The full `ansible` package
    # bundles the collections, so nothing depends on galaxy.ansible.com.
    echo "Installing Ansible..."
    export PATH="$HOME/.local/bin:$PATH"
    pipx install --force --include-deps ansible >/dev/null

    local dir
    dir=$(mktemp -d)
    # shellcheck disable=SC2064
    trap "rm -rf '$dir'" EXIT
    git clone -q --depth 1 --branch "$REPO_REF" "$REPO_URL" "$dir/openclaw-ansible"
    cd "$dir/openclaw-ansible"

    ./run-playbook.sh "$@"
}

main "$@"
