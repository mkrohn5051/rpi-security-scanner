#!/bin/bash
# Trivy Installation Script for Raspberry Pi (ARM64)
# This script installs Trivy security scanner on Debian-based systems

set -e

echo "==================================="
echo "Trivy Security Scanner Installation"
echo "==================================="
echo ""

# Check if running on ARM64
ARCH=$(uname -m)
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
    echo "Warning: This script is designed for ARM64 architecture."
    echo "Detected architecture: $ARCH"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Update package list
echo "[1/4] Updating package list..."
sudo apt-get update

# Install required dependencies
echo "[2/4] Installing dependencies..."
sudo apt-get install -y wget apt-transport-https gnupg lsb-release

# Add Trivy repository
echo "[3/4] Adding Trivy repository..."
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | sudo apt-key add -
echo "deb https://aquasecurity.github.io/trivy-repo/deb $(lsb_release -sc) main" | sudo tee -a /etc/apt/sources.list.d/trivy.list

# Update and install Trivy
sudo apt-get update
echo "[4/4] Installing Trivy..."
sudo apt-get install -y trivy

# Verify installation
echo ""
echo "==================================="
echo "Verifying Trivy installation..."
trivy --version
echo "==================================="
echo ""
echo "✓ Trivy installed successfully!"
echo ""
echo "Next steps:"
echo "  1. Run './scan_containers.sh' to scan your Docker containers"
echo "  2. Run './setup_cron.sh' to schedule automated scans"
echo ""
