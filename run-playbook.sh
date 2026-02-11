#!/bin/bash
set -euo pipefail

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "════════════════════════════════════════════════"
echo "  OpenClaw Ansible Playbook"
echo "  Estimated time: 10-15 minutes"
echo "════════════════════════════════════════════════"
echo ""

# Run the Ansible playbook
if [ "$EUID" -eq 0 ]; then
    ansible-playbook playbook.yml -e ansible_become=false "$@"
    PLAYBOOK_EXIT=$?
else
    ansible-playbook playbook.yml --ask-become-pass "$@"
    PLAYBOOK_EXIT=$?
fi

# After playbook completes successfully, show instructions
if [ $PLAYBOOK_EXIT -eq 0 ]; then
    echo ""
    echo "═══════════════════════════════════════════════════════════"
    echo "✅ INSTALLATION COMPLETE!"
    echo "═══════════════════════════════════════════════════════════"
    echo ""
    echo "🔄 SWITCH TO OPENCLAW USER with:"
    echo ""
    echo "    sudo su - openclaw"
    echo ""
    echo "  OR (alternative):"
    echo ""
    echo "    sudo -u openclaw -i"
    echo ""
    echo "This will switch you to the openclaw user with a proper"
    echo "login shell (loads .bashrc, sets environment correctly)."
    echo ""
    echo "After switching, you'll see the next setup steps:"
    echo "  • Configure OpenClaw (~/.openclaw/config.yml)"
    echo "  • Login to messaging provider (WhatsApp/Telegram/Signal)"
    echo "  • Test the gateway"
    echo "  • Connect Tailscale VPN"
    echo ""
    echo "═══════════════════════════════════════════════════════════"
    echo ""
else
    echo ""
    echo -e "${RED}════════════════════════════════════════════════${NC}"
    echo -e "${RED}✗ Installation failed (exit code: $PLAYBOOK_EXIT)${NC}"
    echo -e "${RED}════════════════════════════════════════════════${NC}"
    echo ""
    echo "Common issues and solutions:"
    echo ""

    case $PLAYBOOK_EXIT in
        2)
            echo -e "${YELLOW}Syntax Error:${NC}"
            echo "  • Check playbook syntax: ansible-playbook playbook.yml --syntax-check"
            echo "  • Ensure all required files are present"
            ;;
        4)
            echo -e "${YELLOW}Connection or Privilege Error:${NC}"
            echo "  • Ensure you have sudo access: sudo -v"
            echo "  • Check if running as correct user"
            echo "  • Verify sudo password was entered correctly"
            ;;
        99)
            echo -e "${YELLOW}Unsupported Operating System:${NC}"
            echo "  • This playbook only supports Debian/Ubuntu"
            echo "  • Detected OS may not be compatible"
            ;;
        *)
            echo -e "${YELLOW}General Error:${NC}"
            echo "  • Review error messages above"
            echo "  • Check system logs: journalctl -xe"
            echo "  • Verify internet connectivity"
            echo "  • Ensure sufficient disk space (10GB+)"
            ;;
    esac

    echo ""
    echo "For help and troubleshooting:"
    echo "  • Documentation: https://github.com/openclaw/openclaw-ansible"
    echo "  • Report issues: https://github.com/openclaw/openclaw-ansible/issues"
    echo ""

    exit $PLAYBOOK_EXIT
fi
