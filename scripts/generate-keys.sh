#!/bin/bash

# WireGuard Key Generation Script
# This script generates public and private keys for WireGuard VPN setup

echo "============================================"
echo "WireGuard Key Generation Script"
echo "============================================"
echo ""

# Check if wg command is available
if ! command -v wg &> /dev/null; then
    echo "Error: WireGuard tools not found."
    echo "Please install WireGuard first:"
    echo "  Ubuntu/Debian: sudo apt install wireguard-tools"
    echo "  RHEL/CentOS: sudo yum install wireguard-tools"
    exit 1
fi

# Create keys directory
KEYS_DIR="$(dirname "$0")/../keys"
mkdir -p "$KEYS_DIR"

echo "Generating keys for Machine 1 (Server)..."
MACHINE1_PRIVATE=$(wg genkey)
MACHINE1_PUBLIC=$(echo "$MACHINE1_PRIVATE" | wg pubkey)

echo "Generating keys for Machine 2 (Client)..."
MACHINE2_PRIVATE=$(wg genkey)
MACHINE2_PUBLIC=$(echo "$MACHINE2_PRIVATE" | wg pubkey)

# Save keys to files
echo "$MACHINE1_PRIVATE" > "$KEYS_DIR/machine1_private.key"
echo "$MACHINE1_PUBLIC" > "$KEYS_DIR/machine1_public.key"
echo "$MACHINE2_PRIVATE" > "$KEYS_DIR/machine2_private.key"
echo "$MACHINE2_PUBLIC" > "$KEYS_DIR/machine2_public.key"

# Set proper permissions
chmod 600 "$KEYS_DIR"/*.key

echo ""
echo "============================================"
echo "Keys Generated Successfully!"
echo "============================================"
echo ""
echo "Machine 1 (Server) Keys:"
echo "  Private Key: $MACHINE1_PRIVATE"
echo "  Public Key:  $MACHINE1_PUBLIC"
echo ""
echo "Machine 2 (Client) Keys:"
echo "  Private Key: $MACHINE2_PRIVATE"
echo "  Public Key:  $MACHINE2_PUBLIC"
echo ""
echo "Keys have been saved to: $KEYS_DIR/"
echo ""
echo "============================================"
echo "Next Steps:"
echo "============================================"
echo ""
echo "1. On Machine 1, edit: task3-wireguard/machine1/wireguard/wg0.conf"
echo "   - Replace YOUR_MACHINE1_PRIVATE_KEY_HERE with: $MACHINE1_PRIVATE"
echo "   - Replace MACHINE2_PUBLIC_KEY_HERE with: $MACHINE2_PUBLIC"
echo ""
echo "2. On Machine 2, edit: task3-wireguard/machine2/wireguard/wg0.conf"
echo "   - Replace YOUR_MACHINE2_PRIVATE_KEY_HERE with: $MACHINE2_PRIVATE"
echo "   - Replace MACHINE1_PUBLIC_KEY_HERE with: $MACHINE1_PUBLIC"
echo "   - Replace MACHINE1_PUBLIC_IP with Machine 1's actual IP address"
echo ""
echo "3. To get Machine 1's IP address, run on Machine 1:"
echo "   ip addr show eth0 | grep 'inet ' | awk '{print \$2}' | cut -d/ -f1"
echo ""
echo "============================================"

# Create a summary file
cat > "$KEYS_DIR/key-mapping.txt" << EOF
WireGuard Key Mapping
=====================

Machine 1 (Server):
  Private Key: $MACHINE1_PRIVATE
  Public Key:  $MACHINE1_PUBLIC
  VPN IP:      10.8.0.1

Machine 2 (Client):
  Private Key: $MACHINE2_PRIVATE
  Public Key:  $MACHINE2_PUBLIC
  VPN IP:      10.8.0.2

Configuration Instructions:
===========================

Machine 1 Configuration (machine1/wireguard/wg0.conf):
  [Interface]
  PrivateKey = $MACHINE1_PRIVATE
  
  [Peer]
  PublicKey = $MACHINE2_PUBLIC

Machine 2 Configuration (machine2/wireguard/wg0.conf):
  [Interface]
  PrivateKey = $MACHINE2_PRIVATE
  
  [Peer]
  PublicKey = $MACHINE1_PUBLIC
  Endpoint = MACHINE1_PUBLIC_IP:51820

EOF

echo "Key mapping saved to: $KEYS_DIR/key-mapping.txt"
echo ""
