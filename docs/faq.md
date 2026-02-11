# Frequently Asked Questions (FAQ)

Common questions about the OpenClaw Ansible playbook.

## General Questions

### What does this playbook install?

The playbook installs and configures:
- **OpenClaw**: AI Gateway application
- **Docker CE**: Container runtime
- **Node.js 22.x**: JavaScript runtime
- **pnpm**: Package manager
- **Cloudflare Tunnel** (cloudflared): Secure tunnel service
- **UFW Firewall**: Network security
- **fail2ban**: Brute-force protection
- **Security hardening**: systemd hardening, Docker isolation

### Which operating systems are supported?

**Supported**:
- Ubuntu 20.04 LTS (Focal)
- Ubuntu 22.04 LTS (Jammy)
- Ubuntu 24.04 LTS (Noble)
- Debian 11 (Bullseye)
- Debian 12 (Bookworm)

**Not supported**:
- CentOS/RHEL
- Fedora
- Arch Linux
- macOS
- Windows (use WSL2 with Ubuntu)

### Is this production-ready?

Yes! The playbook implements:
- Security best practices (8-layer defense)
- Automated security updates
- Firewall configuration
- Service hardening
- Docker isolation
- SSH brute-force protection

However, always:
- Test in a staging environment first
- Review security documentation
- Keep systems updated
- Monitor logs

### How long does installation take?

**Typical installation**: 10-15 minutes

Factors affecting time:
- Internet speed (downloads ~500MB)
- System performance
- Existing package cache
- Number of packages to update

### Can I run this multiple times (idempotent)?

Yes! The playbook is designed to be idempotent:
- Safe to rerun after failure
- Won't duplicate configuration
- Only changes what's necessary
- Updates to latest versions

Rerun to:
- Fix a failed installation
- Update OpenClaw version
- Change configuration variables
- Apply security updates

---

## Installation Questions

### Do I need to be root?

No. The installer will:
- Run as your regular user
- Prompt for sudo password when needed
- Use least-privilege principle

**Don't** run with `sudo ./install.sh` unless you're testing.

### Can I install on a server with existing services?

**Generally yes**, but be aware:

**Safe**:
- Existing web servers (nginx, Apache)
- Databases (PostgreSQL, MySQL)
- Other Node.js applications

**Potential conflicts**:
- Port 3000 (OpenClaw) - change with `openclaw_port`
- Port 22 (SSH) - won't be blocked
- Docker conflicts if already using custom Docker networks

**Firewall considerations**:
- UFW will be enabled
- Only SSH port will be open
- Test in non-production first

### Can I customize the installation?

Yes! See [Variables Reference](variables.md) for options:
- Change ports
- Use different user
- Development vs release mode
- Enable/disable components
- Set resource limits

Example:
```bash
ansible-playbook playbook.yml \
  -e openclaw_port=8080 \
  -e openclaw_user=myuser \
  --ask-become-pass
```

### What if installation fails?

1. **Read the error message** - usually explains the problem
2. **Check [Troubleshooting](troubleshooting.md)** - common issues
3. **Run health check**: `openclaw-healthcheck`
4. **Fix the issue** and rerun playbook (safe, idempotent)
5. **Report bug** if needed: https://github.com/openclaw/openclaw-ansible/issues

The playbook validates variables before starting, so most failures are caught early.

---

## Configuration Questions

### How do I configure OpenClaw after installation?

After installation:
```bash
# Switch to openclaw user
sudo su - openclaw

# Run interactive onboarding
openclaw onboard --install-daemon
```

This will:
- Create configuration file
- Set up messaging provider (WhatsApp/Telegram/Signal)
- Configure AI model
- Install systemd service
- Start OpenClaw

### Where are configuration files located?

```
/home/openclaw/.openclaw/        # Configuration directory
├── config.yml                   # Main configuration
├── credentials/                 # Sensitive data (700 permissions)
├── sessions/                    # Session data
├── data/                        # Application data
└── logs/                        # Log files
```

System configuration:
```
/etc/cloudflared/config.yml      # Cloudflare Tunnel
/etc/systemd/system/openclaw.service  # Systemd service
/etc/docker/daemon.json          # Docker configuration
/etc/ufw/                        # Firewall rules
```

### How do I change the port after installation?

**Option 1**: Edit configuration and restart
```bash
# Edit OpenClaw config
sudo su - openclaw
nano ~/.openclaw/config.yml
# Change: port: 3000 to port: 8080

# Restart service
sudo systemctl restart openclaw
```

**Option 2**: Rerun playbook
```bash
ansible-playbook playbook.yml \
  -e openclaw_port=8080 \
  --ask-become-pass
```

Remember to update Cloudflare Tunnel config if using it.

---

## Security Questions

### Is the firewall blocking my services?

By default, UFW allows:
- **SSH (port 22)**: Incoming allowed
- **All outbound**: Allowed
- **Everything else**: Blocked

OpenClaw runs on localhost:3000 (not exposed).

To expose a service:
```bash
# Allow specific port
sudo ufw allow 8080/tcp

# Check rules
sudo ufw status verbose
```

**Recommended**: Use Cloudflare Tunnel instead of opening ports.

### How do I access OpenClaw remotely?

Three options:

**1. Cloudflare Tunnel** (recommended):
- No ports exposed
- DDoS protection
- Free
- Setup during installation with `-e cloudflared_tunnel_token`

**2. SSH Tunnel**:
```bash
ssh -L 3000:localhost:3000 user@server
# Access: http://localhost:3000
```

**3. VPN** (Tailscale, WireGuard):
- Secure private network
- No public exposure
- Install separately

**Don't**: Expose port 3000 directly to internet.

### Are secrets encrypted?

**During installation**: Plain text (use Ansible Vault for production)

**At rest**:
- Credentials directory: 0700 permissions (owner only)
- systemd environment: Protected by service isolation
- Configuration files: 0644 (readable by user)

**For production**: Use Ansible Vault:
```bash
# Encrypt secrets
ansible-vault create secrets.yml
# Add: cloudflared_tunnel_token: "..."

# Run playbook
ansible-playbook playbook.yml --ask-vault-pass -e @secrets.yml
```

### How are updates handled?

**Automatic** (by default):
- Security updates: `unattended-upgrades` installs daily
- System packages: Updated during playbook run

**Manual**:
- OpenClaw: Rerun playbook or use `pnpm update -g openclaw`
- Docker: System package manager
- Cloudflared: System package manager

**To disable automatic updates**:
```bash
sudo systemctl disable unattended-upgrades
```

---

## Cloudflare Tunnel Questions

### Do I need Cloudflare Tunnel?

**No**, it's optional. But it's recommended for:
- Remote access without VPN
- No port forwarding needed
- DDoS protection
- Free SSL certificates
- Multiple services behind one domain

**Alternatives**:
- SSH tunnel (temporary access)
- VPN (private network)
- Reverse proxy (nginx + SSL cert)

### How do I get a tunnel token?

1. Go to https://one.dash.cloudflare.com/
2. Navigate: **Zero Trust** → **Networks** → **Tunnels**
3. Click **Create a tunnel**
4. Choose **Cloudflared**
5. Name your tunnel
6. Copy the token (long string)
7. Use with: `-e cloudflared_tunnel_token="..."`

### Can I use my existing tunnel?

Yes! If you already have a tunnel:

**Option 1**: Use tunnel token (easy)
```bash
ansible-playbook playbook.yml \
  -e cloudflared_tunnel_token="YOUR_TOKEN" \
  -e cloudflared_domain="example.com"
```

**Option 2**: Manual configuration
1. Install without token: `ansible-playbook playbook.yml`
2. Copy your existing tunnel credentials to `/etc/cloudflared/`
3. Edit `/etc/cloudflared/config.yml`
4. Start service: `sudo systemctl enable --now cloudflared`

### Can I run multiple services through the tunnel?

Yes! Edit `/etc/cloudflared/config.yml`:

```yaml
tunnel: YOUR_TUNNEL_ID
credentials-file: /etc/cloudflared/YOUR_TUNNEL_ID.json

ingress:
  # OpenClaw
  - hostname: openclaw.example.com
    service: http://localhost:3000

  # Another service
  - hostname: app2.example.com
    service: http://localhost:8080

  # Catch-all
  - service: http_status:404
```

Restart: `sudo systemctl restart cloudflared`

---

## Maintenance Questions

### How do I update OpenClaw?

**Release mode** (default):
```bash
sudo su - openclaw
pnpm update -g openclaw
sudo systemctl restart openclaw
```

**Development mode**:
```bash
sudo su - openclaw
cd ~/code/openclaw
git pull
pnpm install
pnpm build
sudo systemctl restart openclaw
```

**Or rerun playbook**:
```bash
ansible-playbook playbook.yml --ask-become-pass
```

### How do I check if everything is working?

```bash
# Run automated health check
openclaw-healthcheck

# Check services
sudo systemctl status openclaw
sudo systemctl status docker
sudo systemctl status cloudflared

# Check logs
sudo journalctl -u openclaw -n 50

# Test web UI
curl http://localhost:3000
```

### How do I restart OpenClaw?

```bash
# As any user with sudo
sudo systemctl restart openclaw

# As openclaw user (if configured with sudo permissions)
systemctl restart openclaw

# View status
sudo systemctl status openclaw
```

### How do I view logs?

```bash
# OpenClaw logs
sudo journalctl -u openclaw -f         # Follow (live)
sudo journalctl -u openclaw -n 100     # Last 100 lines
sudo journalctl -u openclaw --since "1 hour ago"

# Docker logs
sudo journalctl -u docker -f

# Cloudflare Tunnel logs
sudo journalctl -u cloudflared -f

# All errors
sudo journalctl -p err..emerg --since today
```

### How do I backup my configuration?

```bash
# Manual backup
sudo tar -czf openclaw-backup.tar.gz \
  /home/openclaw/.openclaw \
  /etc/cloudflared \
  /etc/systemd/system/openclaw.service

# Restore
sudo tar -xzf openclaw-backup.tar.gz -C /
sudo systemctl daemon-reload
sudo systemctl restart openclaw
```

**Important**: Backup includes credentials - store securely!

---

## Uninstallation Questions

### How do I uninstall OpenClaw?

**Complete removal**:
```bash
# Stop services
sudo systemctl stop openclaw cloudflared
sudo systemctl disable openclaw cloudflared

# Remove packages
sudo apt-get remove --purge nodejs cloudflared docker-ce docker-ce-cli containerd.io
sudo apt-get autoremove

# Remove user and files
sudo deluser --remove-home openclaw

# Remove configurations
sudo rm -rf /etc/cloudflared /etc/docker

# Remove firewall rules (if no other services)
sudo ufw disable
```

**Keep configuration** (for reinstall):
```bash
# Stop services
sudo systemctl stop openclaw

# Remove binary
sudo su - openclaw
rm -rf ~/.local/bin/openclaw
rm -rf ~/.local/share/pnpm
exit

# Keep: ~/.openclaw (configuration and data)
```

### How do I reset to defaults?

```bash
# Stop service
sudo systemctl stop openclaw

# Remove configuration (as openclaw user)
sudo su - openclaw
rm -rf ~/.openclaw
exit

# Run onboarding again
sudo su - openclaw
openclaw onboard --install-daemon
```

---

## Development Questions

### How do I contribute to OpenClaw?

1. Use development mode:
   ```bash
   ansible-playbook playbook.yml \
     -e openclaw_install_mode="development"
   ```

2. Make changes in `~/code/openclaw`
3. Test: `openclaw-rebuild` (alias for rebuild + restart)
4. Commit and push
5. Create pull request

### Can I use a custom branch or fork?

Yes!
```bash
ansible-playbook playbook.yml \
  -e openclaw_install_mode="development" \
  -e openclaw_repo_url="https://github.com/yourfork/openclaw.git" \
  -e openclaw_repo_branch="your-feature-branch"
```

### How do I switch between release and development?

Rerun playbook with different mode:

```bash
# Switch to development
ansible-playbook playbook.yml \
  -e openclaw_install_mode="development"

# Switch back to release
ansible-playbook playbook.yml \
  -e openclaw_install_mode="release"
```

The playbook will handle the switch automatically.

---

## Troubleshooting

For issues not covered here, see:
- [Troubleshooting Guide](troubleshooting.md) - Detailed solutions
- [Variables Reference](variables.md) - Configuration options
- [GitHub Issues](https://github.com/openclaw/openclaw-ansible/issues) - Report bugs

Quick diagnostic:
```bash
openclaw-healthcheck
```

---

## Additional Resources

- **Main Documentation**: https://github.com/openclaw/openclaw
- **Ansible Playbook**: https://github.com/openclaw/openclaw-ansible
- **Community**: Discord/Forum links (if available)
- **Security**: [security.md](security.md)
- **Architecture**: [architecture.md](architecture.md)
