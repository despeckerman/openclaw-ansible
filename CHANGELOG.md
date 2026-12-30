# Changelog

## Unreleased

### Added
- Debian 13, Ubuntu 24.04 and 26.04 support, tested in CI
- Choice of SSH tunnel, Tailscale or Cloudflare Tunnel with Access
- Rootless Podman sandboxes (default), SSH hardening, sysctl settings, daily verified backups
- Settings saved in `/etc/openclaw/vars.yml`

### Changed
- OpenClaw runs as its own systemd user service on port 18789 with Node.js 26
- Cloudflare mode requires Access settings, so existing tunnel users must add them
- Homebrew is opt-in (`openclaw_install_homebrew`)

### Removed
- Older Debian and Ubuntu releases
- sudo rights and default `docker` group membership of the `openclaw` user
- zsh, vim and git customisation
- `cloudflared_tunnel_id`, `cloudflared_domain`, `cloudflared_enable_ssh`
