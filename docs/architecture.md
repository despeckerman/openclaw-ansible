---
title: Architecture
description: Components, task order and file locations
---

# Architecture

```
SSH tunnel ───────────────────────────┐
Tailscale ── tailscaled (Serve) ──────┼─► 127.0.0.1:18789  OpenClaw gateway
Cloudflare Access ── cloudflared ─────┘    (systemd user service of `openclaw`)
                                                 └─► sandboxes: rootless Podman or Docker
```

## Task order

`install.sh` installs Ansible with pipx and runs `run-playbook.sh`, which asks for the access method on the first run. The role then runs: validate, system, ssh, firewall, user, Node.js, sandbox backend, OpenClaw, sandbox image, Tailscale, gateway, cloudflared, backup, verify.

The firewall is up before anything can open a port. Tailscale connects before the gateway, which will not start in Serve mode without it. cloudflared starts after the gateway, so the hostname never fronts an unconfigured one.

## Why a systemd user service

It is OpenClaw's own supported layout: `openclaw gateway`, `doctor` and `update` manage the unit themselves. Lingering keeps it running without a login.

## Files

| Path | Content |
|---|---|
| `/etc/openclaw/vars.yml` | your settings |
| `/etc/openclaw/` | tunnel token, and what was last applied |
| `/home/openclaw/.openclaw/` | OpenClaw configuration and state |
| `/home/openclaw/backups/` | backups |
| `/etc/ssh/sshd_config.d/00-openclaw.conf` | SSH hardening |
| `/etc/sysctl.d/99-openclaw.conf` | kernel parameters |
| `/usr/local/sbin/openclaw-healthcheck` | health check |
