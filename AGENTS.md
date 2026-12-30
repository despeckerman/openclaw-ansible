# Agent Guidelines

## Project Overview

Ansible playbook for automated, hardened OpenClaw installation on Debian/Ubuntu systems.

## Key Principles

1. **Security first**: the firewall is up before anything that can open a port
2. **One command install**: `curl | bash` works on a fresh server
3. **Localhost only**: the gateway and all container ports bind to 127.0.0.1
4. **Least privilege**: the `openclaw` user has no sudo; rootless Podman by default
5. **Never lock the user out** of SSH

Supported: Debian 13, Ubuntu 24.04 and 26.04. Task order and its reasons: [docs/architecture.md](docs/architecture.md).

## Critical Components

- **DOCKER-USER chain** (`/etc/ufw/after.rules`): blocks outside traffic to containers, which bypasses UFW. Never set `iptables: false` in Docker. Never hardcode interface names.
- **Gateway configuration**: applied through `openclaw config patch`, only when the generated settings change, so user edits survive. Stop the gateway before changing auth.
- **Cloudflare**: never publish the tunnel without Access validation in the gateway.

## Code Style

- Loops instead of repeated tasks
- `become_user` for everything in the service user's home. The play itself always escalates; never pass `ansible_become=false`, which silently turns `become_user` into root
- `no_log` on anything that handles a secret; no secrets on command lines or in unit files
- Collections in `requirements.yml` must ship with the `ansible` package, so installs do not need Galaxy
- Comments explain *why*, not *what*

## Testing

```bash
ansible-lint --offline && yamllint . && shellcheck install.sh run-playbook.sh tests/e2e.sh
```

```bash
tests/e2e.sh debian:13
```

The second run must report `changed=0`. After firewall changes also scan from outside (`nmap -Pn -p- <server>`: only SSH) and update `docs/security.md`. Containers do not cover Tailscale login, a live Cloudflare tunnel, swap or reboots; use a VM for those.

## Documentation

Keep it concise. No progress logs, no refactoring summaries. Settings are documented by comments in `roles/openclaw/defaults/main.yml`; do not copy them elsewhere.

## Version Management

- Use semantic versioning for releases
- Tag releases in git
- Update CHANGELOG.md with user-facing changes
- No version numbers in code (use git tags)

## Support Channels

- OpenClaw issues: https://github.com/openclaw/openclaw
- This installer: https://github.com/despeckerman/openclaw-ansible
