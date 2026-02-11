# Troubleshooting Guide

Common issues and solutions for OpenClaw Ansible installation and operation.

## Table of Contents

- [Installation Issues](#installation-issues)
- [Service Issues](#service-issues)
- [Network and Connectivity](#network-and-connectivity)
- [Firewall Issues](#firewall-issues)
- [Docker Issues](#docker-issues)
- [Permission Issues](#permission-issues)
- [Cloudflare Tunnel Issues](#cloudflare-tunnel-issues)
- [Performance Issues](#performance-issues)
- [Diagnostic Commands](#diagnostic-commands)

---

## Installation Issues

### Playbook Fails with "Unsupported OS"

**Symptom**: Installation stops with error about unsupported operating system.

**Cause**: Playbook only supports Debian/Ubuntu Linux.

**Solution**:
```bash
# Check your OS
lsb_release -a

# Supported versions:
# - Ubuntu: 20.04, 22.04, 24.04
# - Debian: 11, 12
```

If you're on an unsupported OS, OpenClaw must be installed manually. See: https://github.com/openclaw/openclaw

---

### Playbook Fails: "Insufficient disk space"

**Symptom**: Installation fails with disk space error.

**Cause**: Less than 10GB available.

**Solution**:
```bash
# Check disk space
df -h /

# Clean up if needed
sudo apt-get clean
sudo apt-get autoremove
docker system prune -a  # If Docker is already installed
```

**Requirement**: Minimum 10GB free space on root filesystem.

---

### Playbook Fails: Variable validation error

**Symptom**: Error message about invalid variable value.

**Example**:
```
✗ Invalid openclaw_port: 80
Port must be between 1024 and 65535 (unprivileged range)
```

**Solution**: Check the [Variables Reference](variables.md) for correct format and values.

**Common mistakes**:
- Port below 1024 (requires root)
- Invalid domain format
- Wrong install mode (must be "release" or "development")

---

### Collection Installation Fails

**Symptom**:
```
ERROR! Failed to install collection
```

**Cause**: Network issues or Ansible Galaxy unavailable.

**Solution**:
```bash
# Manual collection installation
ansible-galaxy collection install community.docker -p ./collections
ansible-galaxy collection install community.general -p ./collections
ansible-galaxy collection install ansible.posix -p ./collections

# Verify installation
ansible-galaxy collection list
```

---

## Service Issues

### OpenClaw Service Won't Start

**Symptom**: `systemctl status openclaw` shows failed or inactive.

**Diagnosis**:
```bash
# Check service status
sudo systemctl status openclaw

# View logs
sudo journalctl -u openclaw -n 50 --no-pager

# Check if binary exists
ls -la /home/openclaw/.local/bin/openclaw
```

**Common causes**:
1. **Not configured yet**: Run `openclaw onboard --install-daemon`
2. **Wrong permissions**: Check file ownership
3. **Missing dependencies**: Reinstall with playbook
4. **Port conflict**: Check if port 3000 is already in use

**Solutions**:
```bash
# Port conflict check
sudo ss -tlnp | grep :3000

# Fix permissions
sudo chown -R openclaw:openclaw /home/openclaw/.openclaw
sudo chmod 700 /home/openclaw/.openclaw/credentials

# Restart service
sudo systemctl restart openclaw
```

---

### Service Keeps Restarting (Crash Loop)

**Symptom**: Service status shows multiple recent restarts.

**Diagnosis**:
```bash
# Check crash history
sudo journalctl -u openclaw | grep -i "start\|exit\|failed"

# View recent errors
sudo journalctl -u openclaw -n 100 --no-pager | grep -i error
```

**Common causes**:
1. Configuration error in `~/.openclaw/config.yml`
2. Missing API keys
3. Database connection issues
4. Memory limit exceeded

**Solution**:
```bash
# Test OpenClaw manually
sudo su - openclaw
openclaw gateway  # Run in foreground to see errors

# Check configuration
nano ~/.openclaw/config.yml

# Check systemd restart limits
systemctl show openclaw | grep StartLimit
```

**Note**: Systemd will stop restarting after 5 failures in 5 minutes. Fix the issue and restart manually.

---

### Docker Service Won't Start

**Symptom**: `systemctl status docker` shows failed.

**Diagnosis**:
```bash
# Check Docker status
sudo systemctl status docker

# View Docker logs
sudo journalctl -u docker -n 50 --no-pager

# Test Docker daemon
sudo dockerd --debug  # Run in foreground
```

**Common causes**:
1. Conflicting installation
2. Corrupted configuration
3. IPtables issues

**Solution**:
```bash
# Reset Docker
sudo systemctl stop docker
sudo rm -rf /var/lib/docker/network
sudo systemctl start docker

# Verify
docker ps
```

---

## Network and Connectivity

### Cannot Access OpenClaw Web UI

**Symptom**: Cannot connect to `http://localhost:3000`

**Diagnosis**:
```bash
# Check if OpenClaw is listening
sudo ss -tlnp | grep :3000

# Test local connection
curl http://localhost:3000

# Check firewall
sudo ufw status verbose
```

**Solutions**:

**If OpenClaw is not listening**:
```bash
# Start the service
sudo systemctl start openclaw

# Or run manually for debugging
sudo su - openclaw
openclaw gateway
```

**If listening but can't connect**:
```bash
# OpenClaw binds to localhost only (by design)
# You must either:
# 1. Use SSH tunnel
ssh -L 3000:localhost:3000 user@server

# 2. Use Cloudflare Tunnel (recommended)
# See Cloudflare Tunnel Issues section
```

---

### Cloudflare Tunnel Not Working

See [Cloudflare Tunnel Issues](#cloudflare-tunnel-issues) section below.

---

## Firewall Issues

### SSH Port Blocked After Installation

**Symptom**: Lost SSH connection after firewall setup.

**Cause**: UFW enabled but SSH not allowed (shouldn't happen with this playbook).

**Prevention**: Playbook allows SSH (port 22) before enabling UFW.

**Recovery**: Access server via console (VPS provider panel) and run:
```bash
sudo ufw allow 22/tcp
sudo ufw reload
```

---

### Docker Containers Exposed to Internet

**Symptom**: Container ports accessible from outside despite UFW.

**Diagnosis**:
```bash
# Check if DOCKER-USER chain exists
sudo iptables -L DOCKER-USER -n

# Should see DROP/REJECT rules
```

**Cause**: Docker bypasses UFW by default.

**Solution** (automatic in playbook):
```bash
# Verify Docker isolation is active
sudo iptables -L DOCKER-USER -n | grep -E "DROP|REJECT"

# If missing, re-run firewall tasks
ansible-playbook playbook.yml --tags firewall --ask-become-pass
```

---

### fail2ban Not Protecting SSH

**Diagnosis**:
```bash
# Check fail2ban status
sudo systemctl status fail2ban

# Check SSH jail
sudo fail2ban-client status sshd

# View bans
sudo fail2ban-client status sshd | grep "Banned IP"
```

**Solution**:
```bash
# Restart fail2ban
sudo systemctl restart fail2ban

# Test ban (from another IP)
# Make 6 failed login attempts
# Should be banned for 1 hour
```

---

## Docker Issues

### Cannot Pull Docker Images

**Symptom**: `docker pull` fails with network error.

**Cause**: DNS issues or Docker daemon not running.

**Solution**:
```bash
# Check Docker daemon
sudo systemctl status docker

# Test Docker network
docker run --rm alpine ping -c 3 8.8.8.8

# Fix DNS (edit /etc/docker/daemon.json)
sudo nano /etc/docker/daemon.json
# Add:
{
  "dns": ["8.8.8.8", "8.8.4.4"]
}

# Restart Docker
sudo systemctl restart docker
```

---

### Permission Denied for Docker Commands

**Symptom**: `permission denied while trying to connect to the Docker daemon socket`

**Cause**: User not in `docker` group.

**Solution**:
```bash
# Add user to docker group
sudo usermod -aG docker openclaw

# Logout and login again, or:
newgrp docker

# Verify
docker ps
```

---

## Permission Issues

### Cannot Access OpenClaw Directories

**Symptom**: Permission denied when accessing `~/.openclaw/`

**Solution**:
```bash
# Fix ownership
sudo chown -R openclaw:openclaw /home/openclaw/.openclaw

# Fix permissions
sudo chmod 755 /home/openclaw/.openclaw
sudo chmod 700 /home/openclaw/.openclaw/credentials
sudo chmod 755 /home/openclaw/.openclaw/data
sudo chmod 755 /home/openclaw/.openclaw/logs
```

---

### Systemd User Services Not Starting

**Symptom**: User services fail with `Failed to connect to bus`

**Cause**: Systemd lingering not enabled or DBus not configured.

**Solution**:
```bash
# Enable lingering
sudo loginctl enable-linger openclaw

# Verify
ls /var/lib/systemd/linger/openclaw

# Check DBus
sudo su - openclaw
echo $DBUS_SESSION_BUS_ADDRESS
# Should show: unix:path=/run/user/1000/bus (or similar)

# If not set, check .bashrc
cat ~/.bashrc | grep DBUS
```

---

## Cloudflare Tunnel Issues

### Tunnel Service Won't Start

**Diagnosis**:
```bash
# Check service
sudo systemctl status cloudflared

# View logs
sudo journalctl -u cloudflared -n 50 --no-pager
```

**Common causes**:
1. Invalid tunnel token
2. Missing credentials file
3. Incorrect configuration

**Solution**:
```bash
# Verify config
sudo cat /etc/cloudflared/config.yml

# Test tunnel manually
sudo cloudflared tunnel --config /etc/cloudflared/config.yml run

# Reinstall with correct token
ansible-playbook playbook.yml \
  -e cloudflared_tunnel_token="CORRECT_TOKEN" \
  -e cloudflared_domain="example.com" \
  --tags cloudflared \
  --ask-become-pass
```

---

### Tunnel Connects But Site Not Accessible

**Symptom**: Tunnel shows "Connected" but site returns 502 Bad Gateway.

**Cause**: OpenClaw service not running or wrong port.

**Solution**:
```bash
# Check OpenClaw is running
sudo systemctl status openclaw

# Verify OpenClaw is listening on correct port
sudo ss -tlnp | grep :3000

# Check tunnel configuration
sudo cat /etc/cloudflared/config.yml
# Ensure: service: http://localhost:3000

# Test local connection
curl http://localhost:3000
```

---

### DNS Not Resolving Tunnel Domain

**Symptom**: DNS lookup fails for `openclaw.example.com`

**Cause**: DNS not routed to tunnel.

**Solution**:
```bash
# List tunnel routes
sudo cloudflared tunnel route dns

# Add DNS route
sudo cloudflared tunnel route dns YOUR_TUNNEL_NAME openclaw.example.com

# Verify DNS
dig openclaw.example.com
nslookup openclaw.example.com
```

---

## Performance Issues

### High Memory Usage

**Diagnosis**:
```bash
# Check memory usage
free -h

# Check OpenClaw memory
ps aux | grep openclaw

# Check systemd limits
systemctl show openclaw | grep Memory
```

**Solution**:
```bash
# Set memory limits (edit variables)
ansible-playbook playbook.yml \
  -e openclaw_memory_limit="1G" \
  --tags openclaw \
  --ask-become-pass

# Or manually edit service file
sudo nano /etc/systemd/system/openclaw.service
# Add under [Service]:
MemoryHigh=1G
MemoryMax=1.5G

# Reload and restart
sudo systemctl daemon-reload
sudo systemctl restart openclaw
```

---

### Slow Response Times

**Potential causes**:
1. Insufficient resources (CPU/memory)
2. Network latency
3. Docker performance issues
4. AI API rate limiting

**Diagnosis**:
```bash
# Check system load
top
htop

# Check logs for slow requests
sudo journalctl -u openclaw | grep -i "slow\|timeout"

# Test API response time
time curl http://localhost:3000
```

---

## Diagnostic Commands

### Quick Health Check

```bash
# Run automated health check
openclaw-healthcheck
```

### System Information

```bash
# OS version
lsb_release -a

# Kernel version
uname -a

# Disk space
df -h

# Memory
free -h

# Running services
systemctl list-units --type=service --state=running | grep -E "openclaw|docker|cloudflared|fail2ban"
```

### Service Logs

```bash
# OpenClaw
sudo journalctl -u openclaw -f

# Docker
sudo journalctl -u docker -f

# Cloudflare Tunnel
sudo journalctl -u cloudflared -f

# fail2ban
sudo journalctl -u fail2ban -f

# All errors (last hour)
sudo journalctl --since "1 hour ago" -p err..emerg
```

### Network Diagnostics

```bash
# Listening ports
sudo ss -tlnp

# Firewall status
sudo ufw status verbose

# iptables rules
sudo iptables -L -n -v
sudo iptables -L DOCKER-USER -n -v

# Test connectivity
ping -c 3 8.8.8.8
curl -I https://api.anthropic.com
```

### File Permissions

```bash
# OpenClaw files
ls -la /home/openclaw/.openclaw/
ls -la /home/openclaw/.local/bin/

# Service files
ls -la /etc/systemd/system/openclaw*
ls -la /etc/cloudflared/
```

---

## Getting Help

If you're still experiencing issues:

1. **Run health check**: `openclaw-healthcheck`
2. **Collect logs**:
   ```bash
   sudo journalctl -u openclaw -n 200 > openclaw.log
   sudo journalctl -u docker -n 200 > docker.log
   sudo journalctl -u cloudflared -n 200 > cloudflared.log
   ```
3. **Document**:
   - Exact error message
   - Steps to reproduce
   - System information (OS version, architecture)
   - What you've tried
4. **Report**: https://github.com/openclaw/openclaw-ansible/issues

Include:
- Output of `openclaw-healthcheck`
- Relevant log files
- System information
- Configuration (redact secrets!)

---

## See Also

- [Variables Reference](variables.md) - Configuration options
- [Security Documentation](security.md) - Security architecture
- [FAQ](faq.md) - Frequently asked questions
- [Configuration Guide](configuration.md) - Post-installation configuration
