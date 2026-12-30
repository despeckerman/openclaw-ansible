#!/bin/bash
# Runs the playbook. On the first interactive run it asks how you want to reach
# the gateway and saves the answers to /etc/openclaw/vars.yml (root-only).
# Extra arguments go to ansible-playbook.
set -euo pipefail
cd "$(dirname "$0")"

VARS_FILE=/etc/openclaw/vars.yml
SUDO=()
ASK_PASS=()
if [ "$EUID" -ne 0 ]; then
    SUDO=(sudo)
    sudo -n true 2>/dev/null || ASK_PASS=(--ask-become-pass)
fi

ask() { # ask VAR "question" [-s]
    local reply
    read -r ${3:+"$3"} -p "$2: " reply </dev/tty
    [ -z "${3:-}" ] || echo >/dev/tty
    printf -v "$1" '%s' "$reply"
}

# JSON strings are valid YAML, so any input is quoted safely.
quote() { python3 -c 'import json, sys; print(json.dumps(sys.stdin.read()), end="")' <<<"$1" | sed 's/\\n"$/"/'; }

configure() {
    local choice key token host team aud email
    cat >/dev/tty <<'EOF'

How do you want to reach the OpenClaw Control UI?
  1) SSH tunnel only  - nothing exposed (default)
  2) Tailscale        - private HTTPS on your tailnet
  3) Cloudflare       - public hostname behind Cloudflare Access
EOF
    ask choice "Choose 1-3"
    {
        echo "---"
        case "$choice" in
            2)
                echo "openclaw_remote_access: tailscale"
                ask key "Tailscale auth key (empty = log in later)" -s
                echo "tailscale_auth_key: $(quote "$key")"
                ;;
            3)
                echo "openclaw_remote_access: cloudflare"
                ask token "Tunnel token" -s
                ask host "Public hostname (openclaw.example.com)"
                ask team "Access team domain (name.cloudflareaccess.com)"
                ask aud "Access application audience (AUD) tag"
                ask email "Email address allowed to sign in"
                echo "cloudflared_tunnel_token: $(quote "$token")"
                echo "cloudflare_hostname: $(quote "$host")"
                echo "cloudflare_access_team_domain: $(quote "$team")"
                echo "cloudflare_access_aud: $(quote "$aud")"
                echo "cloudflare_access_allowed_emails: [$(quote "$email")]"
                ;;
            1 | "") echo "openclaw_remote_access: none" ;;
            *) echo "Invalid choice: $choice" >&2; return 1 ;;
        esac
    } >"$answers"
    "${SUDO[@]}" install -d -m 0700 /etc/openclaw
    "${SUDO[@]}" install -m 0600 "$answers" "$VARS_FILE"
    echo "Saved to $VARS_FILE. Edit it and re-run to change settings."
}

if [[ "$*" != *openclaw_remote_access* && "$*" != *@* ]] && { : </dev/tty; } 2>/dev/null \
    && ! "${SUDO[@]}" test -e "$VARS_FILE"; then
    answers=$(mktemp)
    trap 'rm -f "$answers"' EXIT
    configure
fi

ansible-playbook playbook.yml "${ASK_PASS[@]}" "$@"
