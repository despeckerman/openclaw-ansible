# OpenClaw Ansible Installer

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ansible](https://img.shields.io/badge/Ansible-2.14+-blue.svg)](https://www.ansible.com/)
[![Platform](https://img.shields.io/badge/Platform-Debian%20%7C%20Ubuntu-orange.svg)](https://www.debian.org/)

Automated, hardened installation of [OpenClaw](https://github.com/openclaw/openclaw) with Docker, Homebrew, and Cloudflare Tunnel for Linux (Debian/Ubuntu).

## 🚀 Quick Start (TL;DR)

```bash
curl -fsSL https://raw.githubusercontent.com/openclaw/openclaw-ansible/main/install.sh | bash
```

That's it! The script will:
- ✅ Install all dependencies (Python, pipx, Ansible)
- ✅ Configure security (firewall, fail2ban, Docker isolation)
- ✅ Install Docker and OpenClaw
- ✅ Set up user environment

**Next:** [Configuration Guide](docs/configuration.md) | [Troubleshooting](docs/troubleshooting.md) | [FAQ](docs/faq.md)

**Time**: ~10-15 minutes | **Requirements**: Debian 11+ or Ubuntu 20.04+ | **Sudo** access required

---

## Why pipx for Ansible?

This installer uses **pipx** instead of apt for Ansible because:

- ✅ **Latest version**: Get Ansible 2.16+ instead of apt's outdated 2.10
- ✅ **Isolation**: No conflicts with system Python packages
- ✅ **Easy updates**: `pipx upgrade ansible` for instant updates
- ✅ **Best practice**: pipx is the [officially recommended](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html#installing-and-upgrading-ansible-with-pipx) way to install Ansible

| Method | Version | Isolation | Updates | Status |
|--------|---------|-----------|---------|--------|
| apt | 2.10 (old) | ❌ | Via apt | ⚠️ Outdated |
| pip | 2.16+ | ❌ | Manual | ⚠️ Can break system |
| **pipx** | **2.16+** | **✅** | **`pipx upgrade`** | **✅ Recommended** |

## Features

- 🔒 **Firewall-first**: UFW + Docker isolation
- 🛡️ **Fail2ban**: SSH brute-force protection
- 🔄 **Auto-updates**: Automatic security patches
- 🌐 **Cloudflare Tunnel**: Secure remote access with zero open ports
- 🍺 **Homebrew**: Package manager for Linux
- 🐳 **Docker**: Docker CE + Compose V2
- 🚀 **One-command install**: Complete setup in minutes
- 📦 **Modern Ansible**: Latest version via pipx (isolated, easy to update)
- 📦 **pnpm installation**: Uses `pnpm install -g openclaw@latest`

## Quick Start

### Automated Installation (Recommended)

One-command install with automatic pipx/Ansible setup:

```bash
curl -fsSL https://raw.githubusercontent.com/openclaw/openclaw-ansible/main/install.sh | bash
```

### Manual Installation

If you prefer to install prerequisites manually:

```bash
# 1. Install pipx (if not already installed)
sudo apt update
sudo apt install -y pipx git
pipx ensurepath
exec $SHELL  # Reload shell to get pipx in PATH

# 2. Install Ansible via pipx
pipx install ansible --include-deps --force

# 3. Clone and run installer
git clone https://github.com/openclaw/openclaw-ansible.git
cd openclaw-ansible
ansible-galaxy collection install -r requirements.yml
./run-playbook.sh

# Or for development mode:
ansible-playbook playbook.yml --ask-become-pass -e openclaw_install_mode=development
```

### Updating Ansible

```bash
# Upgrade to latest version
pipx upgrade ansible

# Or reinstall with force
pipx install ansible --include-deps --force

# Install specific version
pipx install ansible==2.16.0 --include-deps --force
```

## Requirements

- Debian 11+ or Ubuntu 20.04+
- Root/sudo access
- Internet connection

## What Gets Installed

- Cloudflare Tunnel (cloudflared)
- UFW firewall (SSH only)
- Fail2ban (SSH protection)
- Unattended-upgrades (security patches)
- Docker CE + Compose V2
- Homebrew package manager
- Node.js 22.x + pnpm
- OpenClaw via `pnpm install -g openclaw@latest`

## Post-Install

### 1. Setup OpenClaw

```bash
sudo su - openclaw
openclaw onboard --install-daemon
```

### 2. Configure Cloudflare Tunnel

If you didn't provide a tunnel token during installation:

```bash
# Login to Cloudflare
sudo cloudflared tunnel login

# Create tunnel
sudo cloudflared tunnel create openclaw

# Configure (edit /etc/cloudflared/config.yml)
sudo nano /etc/cloudflared/config.yml

# Example config:
tunnel: YOUR_TUNNEL_ID
credentials-file: /etc/cloudflared/YOUR_TUNNEL_ID.json
ingress:
  - hostname: openclaw.yourdomain.com
    service: http://localhost:3000
  - service: http_status:404

# Route DNS
sudo cloudflared tunnel route dns openclaw openclaw.yourdomain.com

# Install and start service
sudo cloudflared service install
sudo systemctl enable --now cloudflared

# Check status
sudo systemctl status cloudflared
```

### Automated Tunnel Setup

For automated setup, provide tunnel token during installation:

```bash
ansible-playbook playbook.yml --ask-become-pass \
  -e cloudflared_tunnel_token=your-tunnel-token-here
```

Get tunnel token from: Cloudflare Zero Trust > Access > Tunnels > [Your Tunnel] > Configure

## Configuration Options

All variables in `roles/openclaw/defaults/main.yml`:

| Variable | Default | Description |
|----------|---------|-------------|
| `openclaw_user` | `openclaw` | System user name |
| `openclaw_install_mode` | `release` | `release` or `development` |
| `openclaw_ssh_keys` | `[]` | SSH public keys |
| `cloudflared_tunnel_token` | `""` | Tunnel token for auto-setup |
| `cloudflared_tunnel_id` | `""` | Tunnel ID (manual config) |
| `cloudflared_domain` | `""` | Your domain |
| `cloudflared_enable_ssh` | `false` | SSH via tunnel |
| `nodejs_version` | `22.x` | Node.js version |

### Example Configuration

```bash
# With tunnel token
ansible-playbook playbook.yml --ask-become-pass \
  -e cloudflared_tunnel_token=eyJh... \
  -e cloudflared_domain=example.com

# Development mode
ansible-playbook playbook.yml --ask-become-pass \
  -e openclaw_install_mode=development \
  -e openclaw_repo_url=https://github.com/YOUR_USERNAME/openclaw.git
```

## Security

- **Public ports**: SSH (22) only - no other ports exposed
- **Fail2ban**: SSH protection (5 attempts → 1 hour ban)
- **Automatic updates**: Security patches via unattended-upgrades
- **Docker isolation**: DOCKER-USER chain blocks container exposure
- **Cloudflare Tunnel**: All access via Cloudflare edge (zero open ports for services)
- **Non-root**: OpenClaw runs as unprivileged user
- **Systemd hardening**: NoNewPrivileges, PrivateTmp, ProtectSystem

Verify security:
```bash
# Should show only SSH (22)
sudo ufw status verbose

# External scan (only 22 should be open)
nmap -p- YOUR_SERVER_IP

# Cloudflare Tunnel status
sudo systemctl status cloudflared
```

## Cloudflare Tunnel Advantages

- ✅ **Zero open ports** - Pure outbound connections
- ✅ **Built-in DDoS protection** - Cloudflare's network
- ✅ **Zero Trust access** - Integrate with Cloudflare Access
- ✅ **SSH via tunnel** - No direct SSH exposure
- ✅ **Free for personal use**

## Troubleshooting

### Ansible Not Found After Installation

If `ansible-playbook` is not found after pipx installation:

```bash
# Ensure pipx path is configured
pipx ensurepath

# Reload shell
exec $SHELL

# Or manually add to PATH
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

# Verify Ansible is installed
ansible --version
```

### Ansible Issues

```bash
# Check current version
ansible --version

# Upgrade to latest
pipx upgrade ansible

# Reinstall Ansible completely
pipx install ansible --include-deps --force

# Install specific version
pipx install ansible==2.16.0 --include-deps --force

# Reinstall collections
ansible-galaxy collection install -r requirements.yml --force
```

### Cloudflare Tunnel Not Starting

```bash
# Check logs
sudo journalctl -u cloudflared -f

# Verify config
sudo cloudflared tunnel info YOUR_TUNNEL_ID

# Test connectivity
sudo cloudflared tunnel run YOUR_TUNNEL_NAME
```

### OpenClaw Not Accessible

```bash
# Check service
sudo systemctl status openclaw

# Check if running on localhost
curl http://localhost:3000

# Check tunnel routing
sudo cloudflared tunnel route ip show
```

## Documentation

### Core Documentation
- [**Quick Start**](#-quick-start-tldr) - Get started in 5 minutes
- [**Variables Reference**](docs/variables.md) - Complete variable documentation
- [**Troubleshooting**](docs/troubleshooting.md) - Common issues and solutions
- [**FAQ**](docs/faq.md) - Frequently asked questions

### Technical Documentation
- [Architecture](docs/architecture.md) - System design and components
- [Configuration Guide](docs/configuration.md) - Post-installation configuration
- [Development Mode](docs/development-mode.md) - Contributing and development
- [Security Architecture](docs/security.md) - Security implementation details

### Example Configurations
- [`vars/examples/basic.yml`](vars/examples/basic.yml) - Minimal installation
- [`vars/examples/with-tunnel.yml`](vars/examples/with-tunnel.yml) - Production with Cloudflare Tunnel
- [`vars/examples/development.yml`](vars/examples/development.yml) - Development mode setup

## License

MIT - see [LICENSE](LICENSE)
