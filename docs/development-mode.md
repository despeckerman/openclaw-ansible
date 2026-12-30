---
title: Development mode
description: Run OpenClaw from source
---

# Development mode

```yaml
openclaw_install_mode: development
openclaw_repo_url: https://github.com/openclaw/openclaw.git
openclaw_repo_branch: main
```

The source is in `/home/openclaw/code/openclaw`, and the `openclaw` command links to it. The build is memory-hungry; 8 GB of RAM is a safe size.

A run updates and rebuilds an untouched checkout. If it has local changes or commits, it is never updated, only rebuilt when `HEAD` has moved. After editing:

```bash
sudo -iu openclaw bash -c 'cd ~/code/openclaw && pnpm build && openclaw gateway restart'
```

## Working on this playbook

```bash
tests/e2e.sh debian:13
```

installs the committed state in a systemd container (Docker required), runs it twice and checks the result. CI does this for every supported release.
