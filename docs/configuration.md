---
title: Configuration
description: Settings, Tailscale, Cloudflare Tunnel, updates and backups
---

# Configuration

Settings live in `/etc/openclaw/vars.yml` (root-only, as it can hold secrets). Every setting and its default is in [`defaults/main.yml`](../roles/openclaw/defaults/main.yml); [`vars/examples`](../vars/examples) has starting points. After an edit, run the installer or `./run-playbook.sh` again. `-e name=value` overrides the file for one run.

The playbook writes only its own keys to `~openclaw/.openclaw/openclaw.json`, and only when these settings change, so edits made with `openclaw configure` or the Control UI survive. Use `openclaw_config_overrides` for anything else you want managed:

```yaml
openclaw_config_overrides:
  agents:
    defaults:
      sandbox: {mode: all}
```

## Tailscale

1. In the [DNS settings](https://login.tailscale.com/admin/dns), enable MagicDNS and HTTPS Certificates.
2. Optionally create an [auth key](https://login.tailscale.com/admin/settings/keys). Without one, run `sudo tailscale up` after the install and then run the installer again.

```yaml
openclaw_remote_access: tailscale
tailscale_auth_key: tskey-auth-...
openclaw_ssh_public: false      # optional: SSH over Tailscale only
```

The gateway runs `tailscale serve`; nothing is public. `openclaw_ssh_public: false` takes effect only once Tailscale is connected. `tailscale_identity_auth: true` lets anyone on the tailnet in without the gateway token.

## Cloudflare Tunnel

The gateway accepts only requests carrying a valid Cloudflare Access token for a listed email address, so Access is required.

1. **Access application first**, or the hostname is briefly open: in Zero Trust, add a self-hosted application for `openclaw.example.com` with an Allow policy for your email. Copy its **Application Audience (AUD) tag**.
2. **Tunnel:** in the dashboard under **Networking > Tunnels**, create a tunnel. Copy only the token from the install command (the long string starting `eyJ`); do not run the command.
3. **Route:** in the tunnel's **Routes** tab, add a published application for the hostname with service URL `http://localhost:18789`. Turn on **Protect with Access** as a second check.

```yaml
openclaw_remote_access: cloudflare
cloudflared_tunnel_token: eyJ...
cloudflare_hostname: openclaw.example.com
cloudflare_access_team_domain: example.cloudflareaccess.com
cloudflare_access_aud: ...
cloudflare_access_allowed_emails: [you@example.com]
```

Each new browser also needs approval: `sudo -iu openclaw openclaw devices list`, then `devices approve <id>`.

## Updates

- **OS security updates** install daily. Set `openclaw_auto_reboot: true` to reboot at 04:00 when one needs it.
- **OpenClaw** updates when you run the installer again, after a backup. `openclaw_auto_update: true` lets it update itself. Pin with `openclaw_version: "2026.12.24"`.

## Backups

Daily, verified, last 7 kept in `/home/openclaw/backups`. They contain credentials and stay on the same disk, so also send them [offsite](https://docs.openclaw.ai/cli/backup), encrypted:

```bash
sudo -iu openclaw openclaw storage init offsite
```

after defining the `offsite` location, then:

```bash
sudo -iu openclaw openclaw backup enable --to offsite --every 24h --keep-daily 7
```

`openclaw backup restore <archive> --target <new-directory>` extracts one without touching the live state.
