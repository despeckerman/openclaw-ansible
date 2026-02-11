# OpenClaw Ansible Variables Reference

Complete reference for all configurable variables in the OpenClaw Ansible playbook.

## Table of Contents

- [Quick Start](#quick-start)
- [Core Variables](#core-variables)
- [Cloudflare Tunnel Variables](#cloudflare-tunnel-variables)
- [Node.js Variables](#nodejs-variables)
- [Installation Mode Variables](#installation-mode-variables)
- [SSH Access Variables](#ssh-access-variables)
- [Resource Limits (Optional)](#resource-limits-optional)

## Quick Start

Most users only need to set these variables:

```bash
ansible-playbook playbook.yml \
  -e openclaw_install_mode="release" \
  -e cloudflared_tunnel_token="YOUR_TOKEN" \
  -e cloudflared_domain="example.com"
```

## Core Variables

### `openclaw_user`
- **Type**: string
- **Default**: `openclaw`
- **Required**: No
- **Description**: System user for running OpenClaw
- **Example**: `openclaw_user="openclaw-prod"`
- **Validation**: Must be valid Unix username (lowercase, alphanumeric, underscore, dash)

### `openclaw_home`
- **Type**: path
- **Default**: `/home/openclaw`
- **Required**: No
- **Description**: Home directory for OpenClaw user
- **Example**: `openclaw_home="/opt/openclaw"`
- **Validation**: Must be absolute path

### `openclaw_port`
- **Type**: integer
- **Default**: `3000`
- **Required**: No
- **Description**: Port for OpenClaw web interface
- **Example**: `openclaw_port=8080`
- **Validation**: Must be 1024-65535 (unprivileged port range)
- **Note**: Bound to localhost only for security

### `openclaw_config_dir`
- **Type**: path
- **Default**: `{{ openclaw_home }}/.openclaw`
- **Required**: No
- **Description**: Configuration directory for OpenClaw
- **Note**: Usually not changed; derived from `openclaw_home`

## Cloudflare Tunnel Variables

### `cloudflared_tunnel_token`
- **Type**: string
- **Default**: `""` (empty)
- **Required**: No (but recommended for automated setup)
- **Description**: Cloudflare Tunnel token for automated configuration
- **Example**: `cloudflared_tunnel_token="eyJhIjoiY..."`
- **How to get**: Cloudflare Zero Trust → Access → Tunnels → Create/Configure → Copy token
- **Note**: If provided, requires `cloudflared_domain` to also be set

### `cloudflared_tunnel_id`
- **Type**: string
- **Default**: `""` (empty)
- **Required**: No
- **Description**: Tunnel ID for manual configuration (alternative to token)
- **Example**: `cloudflared_tunnel_id="abcd1234-5678-90ef-ghij-klmnopqrstuv"`
- **Note**: Used when manually setting up tunnel; requires manual config file

### `cloudflared_domain`
- **Type**: string (domain name)
- **Default**: `""` (empty)
- **Required**: Required if `cloudflared_tunnel_token` is set
- **Description**: Your domain name for the tunnel
- **Example**: `cloudflared_domain="example.com"`
- **Validation**: Must be valid FQDN
- **Result**: Creates route to `openclaw.example.com`

### `cloudflared_enable_ssh`
- **Type**: boolean
- **Default**: `false`
- **Required**: No
- **Description**: Enable SSH access via Cloudflare Tunnel
- **Example**: `cloudflared_enable_ssh=true`
- **Result**: Creates route to `ssh.{{ cloudflared_domain }}` → localhost:22
- **Security**: Requires tunnel to be configured properly

### `cloudflared_enable_metrics`
- **Type**: boolean
- **Default**: `false`
- **Required**: No
- **Description**: Enable Prometheus metrics endpoint
- **Example**: `cloudflared_enable_metrics=true`
- **Result**: Metrics available at `localhost:9090`

## Node.js Variables

### `nodejs_version`
- **Type**: string (version format)
- **Default**: `"22.x"`
- **Required**: No
- **Description**: Node.js version to install
- **Example**: `nodejs_version="20.x"`
- **Valid values**: `"18.x"`, `"20.x"`, `"22.x"`
- **Validation**: Must be in format `{major}.x`
- **Note**: Uses NodeSource repository

## Installation Mode Variables

### `openclaw_install_mode`
- **Type**: string (enum)
- **Default**: `"release"`
- **Required**: No
- **Description**: Installation method for OpenClaw
- **Valid values**:
  - `"release"`: Install from npm (production)
  - `"development"`: Build from source (development)
- **Validation**: Must be exactly `"release"` or `"development"`

**Release Mode** (default):
```bash
ansible-playbook playbook.yml -e openclaw_install_mode="release"
```
- Installs: `pnpm install -g openclaw@latest`
- Fast installation
- Stable, tested releases
- Recommended for production

**Development Mode**:
```bash
ansible-playbook playbook.yml -e openclaw_install_mode="development"
```
- Clones: Repository from GitHub
- Builds: From source with `pnpm build`
- Includes: Development aliases (`openclaw-rebuild`, `openclaw-pull`)
- Use for: Testing, development, contributing

### Development Mode Variables

#### `openclaw_repo_url`
- **Type**: string (URL)
- **Default**: `"https://github.com/openclaw/openclaw.git"`
- **Required**: No (only used in development mode)
- **Description**: Git repository URL for source code
- **Example**: `openclaw_repo_url="https://github.com/myorg/openclaw-fork.git"`

#### `openclaw_repo_branch`
- **Type**: string
- **Default**: `"main"`
- **Required**: No (only used in development mode)
- **Description**: Git branch to clone/checkout
- **Example**: `openclaw_repo_branch="feature/new-feature"`

#### `openclaw_code_dir`
- **Type**: path
- **Default**: `"{{ openclaw_home }}/code"`
- **Required**: No
- **Description**: Directory for cloned repository
- **Note**: Usually not changed

## SSH Access Variables

### `openclaw_ssh_keys`
- **Type**: list of strings
- **Default**: `[]` (empty list)
- **Required**: No
- **Description**: SSH public keys for openclaw user
- **Example**:
  ```yaml
  openclaw_ssh_keys:
    - "ssh-ed25519 AAAAC3... user@host1"
    - "ssh-rsa AAAAB3... user@host2"
  ```
- **Validation**: Each key must be valid SSH public key format
- **Supported types**: `ssh-rsa`, `ssh-ed25519`, `ecdsa-*`

## Resource Limits (Optional)

These variables are optional and commented out by default in the systemd service.

### `openclaw_memory_limit`
- **Type**: string (memory size)
- **Default**: Not set (unlimited)
- **Required**: No
- **Description**: Memory limit for OpenClaw service
- **Example**: `openclaw_memory_limit="1G"`
- **Valid formats**: `500M`, `1G`, `2G`
- **Result**: Sets MemoryHigh and MemoryMax (1.2x) in systemd

### `openclaw_cpu_quota`
- **Type**: integer (percentage)
- **Default**: Not set (unlimited)
- **Required**: No
- **Description**: CPU quota as percentage (100% = 1 core)
- **Example**: `openclaw_cpu_quota=80`
- **Valid range**: 1-400 (400% = 4 cores)
- **Result**: Sets CPUQuota in systemd

---

## Common Configuration Examples

### Minimal Installation (All Defaults)
```bash
ansible-playbook playbook.yml --ask-become-pass
```

### Production with Cloudflare Tunnel
```bash
ansible-playbook playbook.yml \
  --ask-become-pass \
  -e cloudflared_tunnel_token="YOUR_TOKEN" \
  -e cloudflared_domain="example.com"
```

### Development Mode
```bash
ansible-playbook playbook.yml \
  --ask-become-pass \
  -e openclaw_install_mode="development" \
  -e openclaw_repo_branch="develop"
```

### Custom Port with SSH Keys
```bash
ansible-playbook playbook.yml \
  --ask-become-pass \
  -e openclaw_port=8080 \
  -e '{"openclaw_ssh_keys":["ssh-ed25519 AAAAC3... user@host"]}'
```

### Using Variables File
Create `vars.yml`:
```yaml
openclaw_port: 8080
openclaw_install_mode: release
cloudflared_tunnel_token: "YOUR_TOKEN"
cloudflared_domain: "example.com"
cloudflared_enable_ssh: true
openclaw_ssh_keys:
  - "ssh-ed25519 AAAAC3... user@host"
```

Run:
```bash
ansible-playbook playbook.yml --ask-become-pass -e @vars.yml
```

---

## Variable Interactions

### Cloudflare Tunnel
- If `cloudflared_tunnel_token` is set:
  - `cloudflared_domain` **must** also be set
  - Tunnel will be automatically configured
  - Service will be installed and started

- If neither token nor tunnel_id is set:
  - cloudflared binary is installed
  - Manual configuration required
  - Instructions displayed during installation

### Installation Mode
- `release` mode:
  - Ignores all `openclaw_repo_*` variables
  - Installs from npm registry
  - No development tools included

- `development` mode:
  - Uses `openclaw_repo_url` and `openclaw_repo_branch`
  - Clones repository
  - Builds from source
  - Includes development aliases

### SSH Keys
- If `openclaw_ssh_keys` is empty:
  - No SSH access configured for openclaw user
  - Must use `sudo su - openclaw` to switch
  - Warning displayed during installation

- If keys are provided:
  - Direct SSH access enabled for openclaw user
  - Keys added to `~/.ssh/authorized_keys`
  - Each key validated for correct format

---

## Security Implications

| Variable | Security Impact | Recommendation |
|----------|----------------|----------------|
| `openclaw_port` | Port binding (localhost only) | Use default 3000 unless conflict |
| `cloudflared_tunnel_token` | Authenticates tunnel | Treat as sensitive; use Ansible Vault |
| `openclaw_ssh_keys` | SSH access to system | Only add trusted keys |
| `cloudflared_enable_ssh` | SSH via internet | Enable only if needed; adds attack surface |
| `openclaw_memory_limit` | DoS protection | Set if running untrusted code |

---

## Validation

All variables are validated before installation begins. If validation fails, you'll see a clear error message with:
- What variable failed
- Why it failed
- What values are acceptable
- Example of correct usage

To test validation without installing:
```bash
ansible-playbook playbook.yml --check -e openclaw_port=invalid
```

---

## Further Reading

- [Configuration Guide](configuration.md) - How to configure OpenClaw after installation
- [Security Documentation](security.md) - Security architecture and best practices
- [Troubleshooting](troubleshooting.md) - Common issues and solutions
- [FAQ](faq.md) - Frequently asked questions
