#!/bin/bash
# OpenClaw System Health Check Script
# This script verifies that all OpenClaw components are properly installed and running

set -euo pipefail

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Print header
echo "════════════════════════════════════════════════════"
echo "  OpenClaw System Health Check"
echo "  $(date)"
echo "════════════════════════════════════════════════════"
echo ""

# Track overall status
ERRORS=0
WARNINGS=0

# Check function
check_item() {
    local name=$1
    local command=$2
    local type=${3:-error}  # error or warning

    if eval "$command" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} $name: OK"
        return 0
    else
        if [ "$type" = "warning" ]; then
            echo -e "${YELLOW}⚠${NC} $name: WARNING"
            ((WARNINGS++))
        else
            echo -e "${RED}✗${NC} $name: FAILED"
            ((ERRORS++))
        fi
        return 1
    fi
}

# Core Components
echo "Core Components:"
echo "────────────────────────────────────────────────────"

# Check OpenClaw binary
if [ -x ~/.local/bin/openclaw ]; then
    VERSION=$(~/.local/bin/openclaw --version 2>&1 || echo "unknown")
    echo -e "${GREEN}✓${NC} OpenClaw binary: installed ($VERSION)"
else
    echo -e "${RED}✗${NC} OpenClaw binary: NOT FOUND"
    ((ERRORS++))
fi

# Check Node.js
if command -v node >/dev/null 2>&1; then
    NODE_VERSION=$(node --version)
    echo -e "${GREEN}✓${NC} Node.js: installed ($NODE_VERSION)"
else
    echo -e "${RED}✗${NC} Node.js: NOT INSTALLED"
    ((ERRORS++))
fi

# Check pnpm
if command -v pnpm >/dev/null 2>&1; then
    PNPM_VERSION=$(pnpm --version)
    echo -e "${GREEN}✓${NC} pnpm: installed ($PNPM_VERSION)"
else
    echo -e "${RED}✗${NC} pnpm: NOT INSTALLED"
    ((ERRORS++))
fi

echo ""
echo "System Services:"
echo "────────────────────────────────────────────────────"

# Check Docker
check_item "Docker daemon" "sudo systemctl is-active --quiet docker"

# Check fail2ban
check_item "fail2ban" "sudo systemctl is-active --quiet fail2ban"

# Check UFW
UFW_STATUS=$(sudo ufw status | grep -i "status:" | awk '{print $2}')
if [ "$UFW_STATUS" = "active" ]; then
    echo -e "${GREEN}✓${NC} UFW Firewall: ACTIVE"
else
    echo -e "${RED}✗${NC} UFW Firewall: INACTIVE"
    ((ERRORS++))
fi

# Check cloudflared (optional)
if command -v cloudflared >/dev/null 2>&1; then
    CLOUDFLARED_VERSION=$(cloudflared --version 2>&1 | head -n1)
    echo -e "${GREEN}✓${NC} cloudflared: installed ($CLOUDFLARED_VERSION)"

    # Check if cloudflared service is running (optional - might not be configured)
    if sudo systemctl is-active --quiet cloudflared 2>/dev/null; then
        echo -e "${GREEN}✓${NC} cloudflared service: RUNNING"
    else
        echo -e "${YELLOW}⚠${NC} cloudflared service: NOT RUNNING (may not be configured)"
        ((WARNINGS++))
    fi
else
    echo -e "${YELLOW}⚠${NC} cloudflared: not installed (optional)"
    ((WARNINGS++))
fi

echo ""
echo "Security Configuration:"
echo "────────────────────────────────────────────────────"

# Check UFW rules
if sudo ufw status numbered | grep -q "22.*ALLOW IN"; then
    echo -e "${GREEN}✓${NC} SSH port (22): ALLOWED"
else
    echo -e "${YELLOW}⚠${NC} SSH port (22): NOT CONFIGURED"
    ((WARNINGS++))
fi

# Check Docker isolation (DOCKER-USER chain)
if sudo iptables -L DOCKER-USER -n >/dev/null 2>&1; then
    if sudo iptables -L DOCKER-USER -n | grep -qE "(DROP|REJECT)"; then
        echo -e "${GREEN}✓${NC} Docker isolation: ACTIVE"
    else
        echo -e "${YELLOW}⚠${NC} Docker isolation: CONFIGURED BUT NO RULES"
        ((WARNINGS++))
    fi
else
    echo -e "${RED}✗${NC} Docker isolation: DOCKER-USER chain NOT FOUND"
    ((ERRORS++))
fi

# Check systemd lingering
if [ -f "/var/lib/systemd/linger/$(whoami)" ]; then
    echo -e "${GREEN}✓${NC} Systemd lingering: ENABLED"
else
    echo -e "${YELLOW}⚠${NC} Systemd lingering: NOT ENABLED"
    ((WARNINGS++))
fi

echo ""
echo "Configuration:"
echo "────────────────────────────────────────────────────"

# Check config directory
if [ -d ~/.openclaw ]; then
    echo -e "${GREEN}✓${NC} Config directory: EXISTS"

    # Check subdirectories
    for dir in sessions credentials data logs; do
        if [ -d ~/.openclaw/$dir ]; then
            echo -e "${GREEN}✓${NC}   - $dir/: EXISTS"
        else
            echo -e "${YELLOW}⚠${NC}   - $dir/: MISSING"
            ((WARNINGS++))
        fi
    done

    # Check credentials permissions
    if [ -d ~/.openclaw/credentials ]; then
        CRED_PERMS=$(stat -c '%a' ~/.openclaw/credentials)
        if [ "$CRED_PERMS" = "700" ]; then
            echo -e "${GREEN}✓${NC}   - credentials/ permissions: SECURE (700)"
        else
            echo -e "${RED}✗${NC}   - credentials/ permissions: INSECURE ($CRED_PERMS, should be 700)"
            ((ERRORS++))
        fi
    fi
else
    echo -e "${RED}✗${NC} Config directory: NOT FOUND"
    ((ERRORS++))
fi

echo ""
echo "Network Status:"
echo "────────────────────────────────────────────────────"

# Show listening ports
echo "Listening ports (excluding localhost-only):"
sudo ss -tlnp | grep LISTEN | grep -v "127.0.0.1" | awk '{print "  " $4}' | sort -u

echo ""
echo "════════════════════════════════════════════════════"
echo "  Health Check Summary"
echo "════════════════════════════════════════════════════"

if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo -e "${GREEN}✓ All checks passed!${NC}"
    echo ""
    echo "System is healthy and ready for use."
    exit 0
elif [ $ERRORS -eq 0 ]; then
    echo -e "${YELLOW}⚠ $WARNINGS warning(s)${NC}"
    echo ""
    echo "System is operational but has minor issues."
    exit 0
else
    echo -e "${RED}✗ $ERRORS error(s), $WARNINGS warning(s)${NC}"
    echo ""
    echo "System has issues that need attention."
    echo "See documentation: https://github.com/openclaw/openclaw"
    exit 1
fi
