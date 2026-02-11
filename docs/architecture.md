---
title: Architecture
description: Technical implementation details
---

# Architecture

## Component Overview

```
┌─────────────────────────────────────────┐
│ Cloudflare Tunnel (outbound only)       │
│ Secure access via Cloudflare edge       │
└──────────────┬──────────────────────────┘
               │
┌──────────────┴──────────────────────────┐
│ UFW Firewall (SSH only)                 │
└──────────────┬──────────────────────────┘
               │
┌──────────────┴──────────────────────────┐
│ DOCKER-USER Chain (iptables)            │
│ Blocks all external container access    │
└──────────────┬──────────────────────────┘
               │
┌──────────────┴──────────────────────────┐
│ OpenClaw (pnpm global)                  │
│ User: openclaw                          │
│ Port: 127.0.0.1:3000                    │
└──────────────────────────────────────────┘
```

## File Structure

```
/home/openclaw/
├── .openclaw/
│   ├── sessions/
│   ├── credentials/    (mode: 0700)
│   ├── data/
│   └── logs/
├── .local/
│   ├── bin/
│   │   └── openclaw    (symlink in dev mode)
│   └── share/pnpm/
└── code/               (dev mode only)
    └── openclaw/

/etc/cloudflared/
└── config.yml

/etc/docker/
└── daemon.json

/etc/ufw/
└── after.rules         (DOCKER-USER chain)
```

## Service Management

OpenClaw runs as a systemd user service installed by `openclaw onboard --install-daemon`:

```bash
systemd → openclaw (pnpm global binary or dev symlink)
```

Cloudflare Tunnel runs as a system service:

```bash
systemd → cloudflared → outbound to Cloudflare edge
```

## Installation Flow

1. **System Tools** (`system-tools.yml`)
   - Install base packages via apt
   - Install Homebrew for Linux

2. **Cloudflare Tunnel** (`cloudflared.yml`)
   - Install cloudflared
   - Configure tunnel (if token provided)

3. **User Creation** (`user.yml`)
   - Create `openclaw` system user
   - Configure scoped sudo (openclaw + cloudflared services)
   - Set up XDG_RUNTIME_DIR and DBus session
   - Add SSH authorized keys

4. **Docker Installation** (`docker.yml`)
   - Install Docker CE + Compose V2
   - Add user to docker group

5. **Firewall Setup** (`firewall.yml`)
   - Install and configure fail2ban (SSH protection)
   - Install and configure unattended-upgrades
   - Install UFW, allow SSH (22/tcp) only
   - Configure DOCKER-USER chain for container isolation
   - Configure Docker daemon

6. **Node.js Installation** (`nodejs.yml`)
   - Add NodeSource repository
   - Install Node.js 22.x
   - Install pnpm globally

7. **OpenClaw Setup** (`openclaw.yml`)
   - Create directory structure
   - Configure pnpm paths
   - Install via pnpm (release) or git clone + build (development)
   - Configure .bashrc

## Key Design Decisions

### Why UFW + DOCKER-USER?

Docker manipulates iptables directly, bypassing UFW. The DOCKER-USER chain is evaluated before Docker's FORWARD chain, allowing us to block traffic before Docker sees it.

### Why Localhost Binding?

Defense in depth. Even if DOCKER-USER fails, localhost binding prevents external access.

### Why Cloudflare Tunnel?

- Zero open ports for services (outbound-only connections)
- Built-in DDoS protection via Cloudflare's network
- Zero Trust access integration
- Free for personal use

### Why Systemd Service?

- Auto-start on boot
- Clean lifecycle management
- Integration with system logs
- Dependency management

## Ansible Task Order

```
main.yml
├── system-tools.yml  (base packages + Homebrew)
├── cloudflared.yml   (Cloudflare Tunnel)
├── user.yml          (create openclaw user + sudo + SSH keys)
├── docker.yml        (install Docker CE)
├── firewall.yml      (fail2ban + unattended-upgrades + UFW + DOCKER-USER)
├── nodejs.yml        (Node.js + pnpm)
└── openclaw.yml      (directory setup + install)
```

Order matters: Docker must be installed before firewall configuration because:
1. `/etc/docker` directory must exist for `daemon.json`
2. Docker service must exist to be restarted after config changes
