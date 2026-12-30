# OpenClaw Ansible Installer

Installs and hardens [OpenClaw](https://docs.openclaw.ai) on one server, reachable over an SSH tunnel, **Tailscale** or **Cloudflare Tunnel**.

**Supported:** Debian 13, Ubuntu 24.04 LTS, Ubuntu 26.04 LTS (amd64, arm64). 10 GB free disk; 4 GB RAM recommended.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/despeckerman/openclaw-ansible/main/install.sh | bash
```

Run it as root or as a user with sudo, preferably logged in with an SSH key. It asks how you want to reach the Control UI:

| Choice | Reachable from | Sign-in | You need |
|---|---|---|---|
| SSH tunnel (default) | your machine | gateway token | nothing |
| Tailscale | your tailnet, HTTPS | gateway token | HTTPS certificates enabled on the tailnet |
| Cloudflare | public hostname | Cloudflare Access | a tunnel and an Access application |

[Setting up Tailscale or Cloudflare](docs/configuration.md)

To review the code first:

```bash
git clone https://github.com/despeckerman/openclaw-ansible.git
```

Then read it and run `./install.sh` from the clone. `OPENCLAW_ANSIBLE_REPO` and `OPENCLAW_ANSIBLE_REF` select the repository and branch it installs from.

## After installing

```bash
sudo -iu openclaw openclaw onboard
```

connects a model provider. Then add a channel with `sudo -iu openclaw openclaw channels add`.

| Task | Command |
|---|---|
| Health check | `sudo openclaw-healthcheck` |
| Security audit | `sudo -iu openclaw openclaw security audit --deep` |
| Logs | `sudo -iu openclaw openclaw logs --follow` |
| Update OpenClaw, or change settings | edit `/etc/openclaw/vars.yml`, then run the installer again |

## What you get

- OpenClaw (latest stable) on Node.js 26, run as an unprivileged user without sudo
- Agent sandboxes in rootless Podman (Docker optional)
- UFW, fail2ban, SSH hardening, sysctl hardening, automatic security updates
- Daily verified local backups, and one before each upgrade

## Documentation

- [Configuration](docs/configuration.md)
- [Security](docs/security.md)
- [Architecture](docs/architecture.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Development mode](docs/development-mode.md)

MIT - see [LICENSE](LICENSE)
