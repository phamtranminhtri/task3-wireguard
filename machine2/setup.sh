#!/bin/bash

# Machine 2 Setup Script
# Run this script on Machine 2 to set up WireGuard client and application

set -e

echo "============================================"
echo "Machine 2 (Client) Setup Script"
echo "============================================"
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Warning: Not running as root. Some operations might require sudo."
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Step 1: Checking prerequisites..."

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo "Error: Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

echo "✓ Docker and Docker Compose are installed"

echo ""
echo "Step 2: Checking WireGuard configuration..."

if [ ! -f "./wireguard/wg0.conf" ]; then
    echo "Error: WireGuard configuration file not found!"
    echo "Please ensure wireguard/wg0.conf exists and is properly configured."
    exit 1
fi

# Check if keys have been replaced
if grep -q "YOUR_MACHINE2_PRIVATE_KEY_HERE" ./wireguard/wg0.conf; then
    echo "Error: WireGuard configuration contains placeholder keys!"
    echo "Please run ../scripts/generate-keys.sh and update the configuration."
    exit 1
fi

# Check if endpoint has been set
if grep -q "MACHINE1_PUBLIC_IP" ./wireguard/wg0.conf; then
    echo "Error: Machine 1's endpoint IP not configured!"
    echo "Please update the Endpoint in wireguard/wg0.conf with Machine 1's IP address."
    exit 1
fi

echo "✓ WireGuard configuration file exists"

echo ""
echo "Step 3: Getting Machine 2 IP address..."

MACHINE2_IP=$(ip addr show eth0 | grep 'inet ' | awk '{print $2}' | cut -d/ -f1 | head -1)

if [ -z "$MACHINE2_IP" ]; then
    echo "Warning: Could not automatically detect IP address."
    read -p "Enter Machine 2 IP: " MACHINE2_IP
fi

echo "Machine 2 IP: $MACHINE2_IP"

echo ""
echo "Step 4: Creating necessary directories..."
mkdir -p ./wireguard/logs
mkdir -p ./app

echo "✓ Directories created"

echo ""
echo "Step 5: Setting proper permissions..."
chmod 600 ./wireguard/wg0.conf
chmod -R 755 ./wireguard

echo "✓ Permissions set"

echo ""
echo "Step 6: Building and starting containers..."

# Use docker compose if available, otherwise docker-compose
if docker compose version &> /dev/null 2>&1; then
    COMPOSE_CMD="docker compose"
else
    COMPOSE_CMD="docker-compose"
fi

$COMPOSE_CMD down 2>/dev/null || true
$COMPOSE_CMD build
$COMPOSE_CMD up -d

echo "✓ Containers started"

echo ""
echo "Step 7: Waiting for containers to initialize..."
sleep 5

echo ""
echo "Step 8: Checking container status..."
$COMPOSE_CMD ps

echo ""
echo "Step 9: Checking WireGuard connection..."
echo "Waiting for WireGuard handshake..."
sleep 3

docker exec wireguard-client wg show 2>/dev/null || echo "WireGuard interface initializing..."

echo ""
echo "Step 10: Testing VPN connectivity..."
echo "Attempting to ping Machine 1 (10.8.0.1)..."
docker exec wireguard-client ping -c 4 10.8.0.1 2>/dev/null || echo "Note: If ping fails, check that Machine 1 is running and firewall allows UDP 51820"

echo ""
echo "============================================"
echo "Setup Complete!"
echo "============================================"
echo ""
echo "Machine 2 Information:"
echo "  IP Address: $MACHINE2_IP"
echo "  VPN IP: 10.8.0.2"
echo "  Database Service Port: 6379"
echo ""
echo "Container Status:"
$COMPOSE_CMD ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
echo ""
echo "Next Steps:"
echo "1. Verify VPN connection: docker exec wireguard-client ping -c 4 10.8.0.1"
echo "2. Check WireGuard handshake: docker exec wireguard-client wg show"
echo "3. Test application connectivity"
echo "4. Run performance tests from scripts/ directory"
echo ""
echo "Useful Commands:"
echo "  View logs:           $COMPOSE_CMD logs -f"
echo "  Check WireGuard:     docker exec wireguard-client wg show"
echo "  Stop containers:     $COMPOSE_CMD down"
echo "  Restart containers:  $COMPOSE_CMD restart"
echo ""
