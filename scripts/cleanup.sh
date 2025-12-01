#!/bin/bash

# Cleanup Script for WireGuard VPN Setup
# Stops and removes all containers and cleans up resources

echo "============================================"
echo "WireGuard VPN Cleanup Script"
echo "============================================"
echo ""

read -p "This will stop and remove all WireGuard containers. Continue? (y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cleanup cancelled."
    exit 0
fi

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACHINE1_DIR="$CURRENT_DIR/../machine1"
MACHINE2_DIR="$CURRENT_DIR/../machine2"

# Determine which machine we're on and clean up
if [ -d "$MACHINE1_DIR" ] && docker ps -a | grep -q "wireguard-server"; then
    echo "Cleaning up Machine 1..."
    cd "$MACHINE1_DIR"
    
    if docker compose version &> /dev/null 2>&1; then
        docker compose down -v
    else
        docker-compose down -v 2>/dev/null || true
    fi
    
    echo "✓ Machine 1 containers removed"
fi

if [ -d "$MACHINE2_DIR" ] && docker ps -a | grep -q "wireguard-client"; then
    echo "Cleaning up Machine 2..."
    cd "$MACHINE2_DIR"
    
    if docker compose version &> /dev/null 2>&1; then
        docker compose down -v
    else
        docker-compose down -v 2>/dev/null || true
    fi
    
    echo "✓ Machine 2 containers removed"
fi

echo ""
read -p "Remove generated keys and logs? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "$CURRENT_DIR/../keys" 2>/dev/null
    rm -rf "$MACHINE1_DIR/wireguard/logs" 2>/dev/null
    rm -rf "$MACHINE2_DIR/wireguard/logs" 2>/dev/null
    echo "✓ Keys and logs removed"
fi

echo ""
read -p "Remove test results? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "$CURRENT_DIR/../results" 2>/dev/null
    echo "✓ Test results removed"
fi

echo ""
echo "============================================"
echo "Cleanup Complete!"
echo "============================================"
echo ""
echo "To start fresh:"
echo "  1. Run scripts/generate-keys.sh"
echo "  2. Update WireGuard configurations"
echo "  3. Run machine1/setup.sh on Machine 1"
echo "  4. Run machine2/setup.sh on Machine 2"
echo ""
