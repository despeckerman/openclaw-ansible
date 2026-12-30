---
title: Security
description: What is hardened, why, and what remains your job
---

# Security

| Layer | What |
|---|---|
| Firewall | UFW denies incoming traffic except SSH, on the ports sshd really uses, and 41641/udp with Tailscale. It is up before anything else is installed |
| Gateway | Bound to 127.0.0.1. Token auth, or Cloudflare Access identity checks |
| Service user | No sudo and no password. Not in the `docker` group unless you choose Docker |
| Sandbox | Sessions other than your own main one run in containers with no network, a read-only root and no capabilities |
| SSH | No root password login. Passwords are disabled if the installing user has an SSH key. fail2ban with growing bans |
| Tunnel | `cloudflared` runs as a throwaway user in a restricted unit; its token is not in the unit file or process list |
| Updates | OS security updates, Tailscale and cloudflared install daily. Docker updates when you run the installer, because it may restart containers |
| Kernel | sysctl restrictions on BPF, ptrace, kernel pointers and redirects |

## Choices worth knowing

- **Podman or Docker.** The `docker` group is equivalent to root, so a compromised gateway could take the host. Choose `openclaw_sandbox_backend: docker` only if you need the sandboxed browser.
- **Docker and UFW.** Published container ports bypass UFW. The `DOCKER-USER` rules in `/etc/ufw/after.rules` drop outside traffic to containers. Never set `iptables: false` in Docker; it breaks container networking.
- **Main session.** With the default `openclaw_sandbox_mode: non-main`, your own main session runs tools as the `openclaw` user on the host. Use `all` to sandbox it as well.
- **SSH passwords.** If you installed without an SSH key, password login stays on to avoid a lockout. Add a key and run the installer again.

## Your part

- Prompt injection is not solved by any of this. Give the agent its own accounts with minimal rights.
- Use your provider's firewall and snapshots as well, and send backups offsite.
- Set a spending limit with your model provider.

## Verify

```bash
sudo openclaw-healthcheck
```

```bash
sudo -iu openclaw openclaw security audit --deep
```

From another machine, `nmap -Pn -p- <server>` should show only SSH.
