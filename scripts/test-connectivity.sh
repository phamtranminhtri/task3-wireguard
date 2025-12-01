#!/bin/bash

# WireGuard VPN Connectivity Test Script
# Tests the VPN connection between Machine 1 and Machine 2

echo "============================================"
echo "WireGuard VPN Connectivity Test"
echo "============================================"
echo ""

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACHINE1_DIR="$CURRENT_DIR/../machine1"
MACHINE2_DIR="$CURRENT_DIR/../machine2"

# Determine which machine we're on
if [ -d "$MACHINE1_DIR/wireguard" ] && docker ps | grep -q "wireguard-server"; then
    MACHINE="machine1"
    CONTAINER="wireguard-server"
    LOCAL_VPN_IP="10.8.0.1"
    REMOTE_VPN_IP="10.8.0.2"
    REMOTE_MACHINE="Machine 2"
elif [ -d "$MACHINE2_DIR/wireguard" ] && docker ps | grep -q "wireguard-client"; then
    MACHINE="machine2"
    CONTAINER="wireguard-client"
    LOCAL_VPN_IP="10.8.0.2"
    REMOTE_VPN_IP="10.8.0.1"
    REMOTE_MACHINE="Machine 1"
else
    echo "Error: Could not determine machine or WireGuard container not running."
    echo "Please ensure WireGuard is running on this machine."
    exit 1
fi

echo "Running tests from: $MACHINE"
echo "Local VPN IP: $LOCAL_VPN_IP"
echo "Remote VPN IP: $REMOTE_VPN_IP"
echo ""

echo "Test 1: WireGuard Interface Status"
echo "-----------------------------------"
docker exec "$CONTAINER" wg show
echo ""

echo "Test 2: WireGuard Interface Configuration"
echo "-----------------------------------------"
docker exec "$CONTAINER" ip addr show wg0 2>/dev/null || echo "WireGuard interface not found!"
echo ""

echo "Test 3: Routing Table"
echo "--------------------"
docker exec "$CONTAINER" ip route | grep wg0
echo ""

echo "Test 4: Ping Test to $REMOTE_MACHINE"
echo "----------------------------------------"
if docker exec "$CONTAINER" ping -c 4 -W 2 "$REMOTE_VPN_IP"; then
    echo "✓ VPN connectivity successful!"
else
    echo "✗ VPN connectivity failed!"
    echo ""
    echo "Troubleshooting tips:"
    echo "1. Ensure both machines are running WireGuard containers"
    echo "2. Check firewall allows UDP port 51820"
    echo "3. Verify WireGuard configuration keys are correct"
    echo "4. Check Machine 1's endpoint IP is reachable from Machine 2"
fi
echo ""

echo "Test 5: DNS Resolution (if configured)"
echo "--------------------------------------"
docker exec "$CONTAINER" nslookup google.com 2>/dev/null || echo "DNS not configured (optional)"
echo ""

echo "Test 6: Check for Handshake"
echo "---------------------------"
if docker exec "$CONTAINER" wg show | grep -q "latest handshake"; then
    HANDSHAKE=$(docker exec "$CONTAINER" wg show | grep "latest handshake")
    echo "✓ Handshake detected: $HANDSHAKE"
else
    echo "✗ No handshake detected - peer may not be connected"
fi
echo ""

echo "Test 7: Bandwidth Test (simple)"
echo "-------------------------------"
echo "Testing connection speed (this may take a few seconds)..."
if docker exec "$CONTAINER" ping -c 10 -i 0.2 "$REMOTE_VPN_IP" > /tmp/ping_test.txt 2>&1; then
    AVG_RTT=$(cat /tmp/ping_test.txt | grep "avg" | awk -F'/' '{print $5}')
    echo "Average RTT: ${AVG_RTT} ms"
else
    echo "Bandwidth test failed"
fi
echo ""

echo "============================================"
echo "Test Summary"
echo "============================================"
echo ""

# Summary check
if docker exec "$CONTAINER" ping -c 1 -W 2 "$REMOTE_VPN_IP" > /dev/null 2>&1; then
    echo "Status: ✓ VPN CONNECTION SUCCESSFUL"
    echo ""
    echo "Your WireGuard VPN tunnel is working correctly!"
    echo "You can now test application-level connectivity."
else
    echo "Status: ✗ VPN CONNECTION FAILED"
    echo ""
    echo "Please check the following:"
    echo "1. Both WireGuard containers are running"
    echo "2. Firewall rules allow UDP port 51820"
    echo "3. Configuration files have correct keys"
    echo "4. Endpoint IP is correct and reachable"
    echo ""
    echo "For detailed logs, run:"
    echo "  docker logs $CONTAINER"
fi
echo ""
