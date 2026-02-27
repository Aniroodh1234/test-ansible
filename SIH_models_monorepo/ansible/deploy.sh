#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# Production Deployment Script for SIH Models Monorepo
# Run this from WSL: bash deploy.sh
# ═══════════════════════════════════════════════════════════════════════════════
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# ─── Colors ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()   { echo -e "${GREEN}[✔]${NC} $1"; }
warn()  { echo -e "${YELLOW}[⚠]${NC} $1"; }
err()   { echo -e "${RED}[✖]${NC} $1"; }
info()  { echo -e "${CYAN}[→]${NC} $1"; }

# ─── Fix WSL world-writable directory issue ───────────────────────────────────
# WSL mounts Windows drives with 777 permissions. Ansible refuses to load
# ansible.cfg from world-writable directories for security reasons.
# Setting ANSIBLE_CONFIG explicitly overrides this check.
export ANSIBLE_CONFIG="$SCRIPT_DIR/ansible.cfg"
log "Set ANSIBLE_CONFIG=$ANSIBLE_CONFIG"

# ─── Check Prerequisites ─────────────────────────────────────────────────────
echo ""
info "Checking prerequisites..."

# Check Terraform
if ! command -v terraform &> /dev/null; then
    err "Terraform is not installed. Install it first:"
    echo "    sudo apt-get update && sudo apt-get install -y gnupg software-properties-common"
    echo "    wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null"
    echo "    echo \"deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com \$(lsb_release -cs) main\" | sudo tee /etc/apt/sources.list.d/hashicorp.list"
    echo "    sudo apt update && sudo apt install terraform"
    exit 1
fi
log "Terraform $(terraform version -json 2>/dev/null | python3 -c 'import sys,json;print(json.load(sys.stdin)["terraform_version"])' 2>/dev/null || terraform version | head -1) found"

# Check Ansible
if ! command -v ansible-playbook &> /dev/null; then
    err "Ansible is not installed. Install it first:"
    echo "    sudo apt update && sudo apt install -y ansible"
    echo "    pip3 install ansible"
    exit 1
fi
log "Ansible $(ansible --version | head -1) found"

# Check community.general collection (for terraform module)
if ! ansible-galaxy collection list community.general &> /dev/null; then
    warn "Installing community.general Ansible collection..."
    ansible-galaxy collection install community.general
fi
log "community.general collection available"

# Check community.aws collection (for aws_secret lookup)
if ! ansible-galaxy collection list community.aws &> /dev/null; then
    warn "Installing community.aws Ansible collection..."
    ansible-galaxy collection install community.aws
fi
log "community.aws collection available"

# ─── Check AWS Credentials ───────────────────────────────────────────────────
echo ""
info "Checking AWS credentials..."

if [ -z "${AWS_ACCESS_KEY_ID:-}" ] || [ -z "${AWS_SECRET_ACCESS_KEY:-}" ]; then
    if [ -f ~/.aws/credentials ]; then
        log "AWS credentials found at ~/.aws/credentials"
    else
        err "AWS credentials not found!"
        echo ""
        echo "  Option 1: Set environment variables before running this script:"
        echo "    export AWS_ACCESS_KEY_ID=your_access_key"
        echo "    export AWS_SECRET_ACCESS_KEY=your_secret_key"
        echo "    export AWS_DEFAULT_REGION=ap-south-1"
        echo ""
        echo "  Option 2: Configure AWS CLI:"
        echo "    aws configure"
        echo ""
        exit 1
    fi
else
    log "AWS credentials found in environment variables"
fi

# Set default region if not set
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-south-1}"
log "AWS Region: $AWS_DEFAULT_REGION"

# ─── Check SSH Key ────────────────────────────────────────────────────────────
echo ""
info "Checking SSH key..."

if [ ! -f ~/.ssh/id_rsa ]; then
    warn "~/.ssh/id_rsa not found. Generating SSH key pair..."
    ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N "" -q
    log "SSH key pair generated"
    # Copy public key to terraform directory
    cp ~/.ssh/id_rsa.pub "$SCRIPT_DIR/terraform/id_rsa.pub"
    log "Public key copied to terraform/id_rsa.pub"
else
    log "SSH key found at ~/.ssh/id_rsa"
    # Ensure the terraform dir has the matching public key
    if [ -f ~/.ssh/id_rsa.pub ]; then
        cp ~/.ssh/id_rsa.pub "$SCRIPT_DIR/terraform/id_rsa.pub"
        log "Updated terraform/id_rsa.pub with current public key"
    fi
fi

# ─── Terraform Init ──────────────────────────────────────────────────────────
echo ""
info "Initializing Terraform..."
cd "$SCRIPT_DIR/terraform"
terraform init -input=false
log "Terraform initialized"

# ─── Terraform Plan (preview) ────────────────────────────────────────────────
echo ""
info "Planning infrastructure changes..."
terraform plan -input=false -out=tfplan
log "Terraform plan created"

# ─── Confirm before applying ─────────────────────────────────────────────────
echo ""
echo -e "${YELLOW}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW} Review the plan above. This will create AWS resources.${NC}"
echo -e "${YELLOW}═══════════════════════════════════════════════════════════════${NC}"
read -p "Apply Terraform and run Ansible deployment? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled."
    exit 0
fi

# ─── Run Full Deployment via Ansible ──────────────────────────────────────────
echo ""
cd "$SCRIPT_DIR"
info "Starting full deployment (Terraform + Ansible)..."
echo ""

ansible-playbook deploy.yml -v

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN} Deployment Complete!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# Show outputs
cd "$SCRIPT_DIR/terraform"
echo -e "${CYAN}Instance IPs:${NC}"
terraform output -json | python3 -c "
import sys, json
data = json.load(sys.stdin)
for key in ['abuse_ip', 'vision_ip', 'voice_ip']:
    if key in data:
        print(f'  {key}: {data[key][\"value\"]}')
if 'ssh_commands' in data:
    print()
    print('SSH Commands:')
    for name, cmd in data['ssh_commands']['value'].items():
        print(f'  {name}: {cmd}')
"
echo ""
echo -e "${YELLOW}Don't forget to set up DNS A records:${NC}"
echo "  vision-ani.adityahota.online → Vision IP"
echo "  voice-ani.adityahota.online  → Voice IP"
echo "  toxic-ani.adityahota.online  → Abuse IP"
