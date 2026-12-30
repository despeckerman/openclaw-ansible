---
title: Troubleshooting
description: Common problems and how to find their cause
---

# Troubleshooting

Start with:

```bash
sudo openclaw-healthcheck
```

```bash
sudo -iu openclaw openclaw doctor
```

## Gateway does not start

```bash
sudo journalctl -n 100 _SYSTEMD_USER_UNIT=openclaw-gateway.service
```

With Tailscale, check that `tailscale status` is connected and HTTPS Certificates are enabled: the gateway waits for Serve.

Always use `sudo -iu openclaw`. Plain `sudo -u` lacks the login environment, so `openclaw` and `systemctl --user` fail.

## Tailscale is not connected

Run `sudo tailscale up`, open the link, then run the installer again.

## Cloudflare

| Symptom | Cause |
|---|---|
| 502 | The route's service URL is not `http://localhost:18789`, or the gateway is down |
| 401 after signing in | Wrong AUD tag or team domain, or the email is not in `cloudflare_access_allowed_emails` |
| No sign-in page | No Access application covers the hostname |
| Tunnel down | `sudo journalctl -u cloudflared`; outbound port 7844 must be open |

## Locked out of SSH

Use the provider's console:

```bash
sudo ufw allow 22/tcp
```

If keys are the problem, delete `/etc/ssh/sshd_config.d/00-openclaw.conf` and reload ssh. To unban an address: `sudo fail2ban-client set sshd unbanip <address>`.

## Sandbox errors

`sudo -iu openclaw podman info` must succeed, and `podman image inspect openclaw-sandbox:trixie-slim` must find the image. Run the installer again to rebuild it.

## Start over with the configuration

```bash
sudo rm /etc/openclaw/config.sha256
```

The next run then applies the playbook's settings again.
