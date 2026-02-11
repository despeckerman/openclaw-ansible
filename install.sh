#!/bin/bash
set -euo pipefail

# OpenClaw Ansible Installer (Linux Only)

export TERM=xterm-256color
export COLORTERM=truecolor

TEMP_DIR=$(mktemp -d)

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Cleanup function
cleanup() {
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        echo ""
        echo -e "${RED}════════════════════════════════════════${NC}"
        echo -e "${RED}✗ Installation failed (exit code: $exit_code)${NC}"
        echo -e "${RED}════════════════════════════════════════${NC}"
        echo ""
        echo "Check the error messages above for details."
        echo "For help, visit: https://github.com/openclaw/openclaw-ansible/issues"
    fi
    rm -rf "$TEMP_DIR" 2>/dev/null || true
}
trap cleanup EXIT

# Prerequisites check function
check_prerequisites() {
    echo -e "${YELLOW}Checking system requirements...${NC}"

    # Check disk space (10GB minimum)
    local available_space
    available_space=$(df / | tail -1 | awk '{print $4}')
    local available_gb=$((available_space / 1024 / 1024))

    if [ "$available_space" -lt 10485760 ]; then
        echo -e "${RED}✗ Insufficient disk space${NC}"
        echo "  Need: 10GB, Available: ${available_gb}GB"
        exit 1
    else
        echo -e "${GREEN}✓ Disk space: ${available_gb}GB available${NC}"
    fi

    # Check memory (2GB recommended)
    local available_memory
    available_memory=$(free -m | awk 'NR==2 {print $2}')

    if [ "$available_memory" -lt 2048 ]; then
        echo -e "${YELLOW}⚠  Warning: Low memory detected (${available_memory}MB)${NC}"
        echo -e "${YELLOW}   Recommended: 2GB+ for optimal performance${NC}"
    else
        echo -e "${GREEN}✓ Memory: ${available_memory}MB available${NC}"
    fi

    # Check internet connectivity
    if ! ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
        echo -e "${RED}✗ No internet connectivity${NC}"
        echo "  Internet connection is required for installation"
        exit 1
    else
        echo -e "${GREEN}✓ Internet connectivity: OK${NC}"
    fi

    echo -e "${GREEN}✓ All prerequisites met${NC}"
    echo ""
}

echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   OpenClaw Ansible Installer           ║${NC}"
echo -e "${GREEN}║   Linux (Debian/Ubuntu) Only           ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
echo ""
echo "Estimated installation time: 10-15 minutes"
echo ""

# Check prerequisites
check_prerequisites

# Verify Linux with apt
if ! command -v apt-get &> /dev/null; then
    echo -e "${RED}Error: This installer only supports Debian/Ubuntu Linux${NC}"
    echo -e "${RED}Detected OS: $(uname -s)${NC}"
    exit 1
fi

echo -e "${GREEN}Detected: Debian/Ubuntu Linux${NC}"

# Check sudo
if [ "$EUID" -eq 0 ]; then
    SUDO=""
    ANSIBLE_EXTRA_VARS="-e ansible_become=false"
else
    if ! command -v sudo &> /dev/null; then
        echo -e "${RED}Error: sudo is not installed${NC}"
        exit 1
    fi
    SUDO="sudo"
    ANSIBLE_EXTRA_VARS="--ask-become-pass"
fi

echo -e "${GREEN}[1/5] Installing prerequisites...${NC}"

# Install Python3 and pipx if not present
if ! command -v python3 &> /dev/null; then
    echo -e "${YELLOW}Installing Python3...${NC}"
    $SUDO apt-get update -qq
    $SUDO apt-get install -y python3 python3-pip python3-venv git
else
    echo -e "${GREEN}✓ Python3 already installed${NC}"
fi

# Install pipx
if ! command -v pipx &> /dev/null; then
    echo -e "${YELLOW}Installing pipx...${NC}"
    $SUDO apt-get update -qq
    $SUDO apt-get install -y pipx

    # Ensure pipx path is available
    pipx ensurepath

    # Add pipx to current PATH for this session
    export PATH="$HOME/.local/bin:$PATH"

    echo -e "${GREEN}✓ pipx installed${NC}"
else
    echo -e "${GREEN}✓ pipx already installed${NC}"
fi

# Install Ansible via pipx
echo -e "${GREEN}[2/5] Installing Ansible...${NC}"
if ! command -v ansible-playbook &> /dev/null; then
    echo -e "${YELLOW}Installing Ansible via pipx (latest version)...${NC}"
    pipx install ansible --include-deps --force
    echo -e "${GREEN}✓ Ansible installed${NC}"
else
    ANSIBLE_VERSION=$(ansible --version | head -n1)
    echo -e "${GREEN}✓ Ansible already installed: ${ANSIBLE_VERSION}${NC}"
fi

# Ensure ansible is in PATH
export PATH="$HOME/.local/bin:$PATH"

echo -e "${GREEN}[3/5] Downloading playbook...${NC}"
cd "$TEMP_DIR"
git clone https://github.com/openclaw/openclaw-ansible.git
cd openclaw-ansible

echo -e "${GREEN}[4/5] Installing Ansible collections...${NC}"
ansible-galaxy collection install -r requirements.yml

echo -e "${GREEN}[5/5] Running Ansible playbook...${NC}"
if [ "$EUID" -ne 0 ]; then
    echo -e "${YELLOW}You will be prompted for your sudo password.${NC}"
fi
echo ""

./run-playbook.sh $ANSIBLE_EXTRA_VARS

# Cleanup will be handled by trap
cd /

echo ""
echo -e "${GREEN}════════════════════════════════════════${NC}"
echo -e "${GREEN}✓ Installation complete!${NC}"
echo -e "${GREEN}════════════════════════════════════════${NC}"
echo ""
echo "Next steps:"
echo "1. Switch to openclaw user: sudo su - openclaw"
echo "2. Run onboarding: openclaw onboard --install-daemon"
echo "3. Check system health: openclaw-healthcheck"
echo ""
echo "Documentation: https://github.com/openclaw/openclaw"
