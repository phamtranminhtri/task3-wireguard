#!/bin/bash

# Machine 1 Setup Script
# Run this script on Machine 1 to set up WireGuard server and application

set -e

echo "============================================"
echo "Machine 1 (Server) Setup Script"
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
if grep -q "YOUR_MACHINE1_PRIVATE_KEY_HERE" ./wireguard/wg0.conf; then
    echo "Error: WireGuard configuration contains placeholder keys!"
    echo "Please run ../scripts/generate-keys.sh and update the configuration."
    exit 1
fi

echo "✓ WireGuard configuration file exists"

echo ""
echo "Step 3: Getting Machine 1 IP address..."

MACHINE1_IP=$(ip addr show eth0 | grep 'inet ' | awk '{print $2}' | cut -d/ -f1 | head -1)

if [ -z "$MACHINE1_IP" ]; then
    echo "Warning: Could not automatically detect IP address."
    echo "Please provide Machine 1's IP address manually."
    read -p "Enter Machine 1 IP: " MACHINE1_IP
fi

echo "Machine 1 IP: $MACHINE1_IP"
echo "Share this IP with Machine 2 for the WireGuard Endpoint configuration."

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
echo "Step 9: Checking WireGuard interface..."
docker exec wireguard-server wg show 2>/dev/null || echo "WireGuard interface not ready yet (this is normal if peer hasn't connected)"

echo ""
echo "============================================"
echo "Setup Complete!"
echo "============================================"
echo ""
echo "Machine 1 Information:"
echo "  IP Address: $MACHINE1_IP"
echo "  VPN IP: 10.8.0.1"
echo "  WireGuard Port: 51820/udp"
echo "  Backend API Port: 5000"
echo ""
echo "Container Status:"
$COMPOSE_CMD ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
echo ""
echo "Next Steps:"
echo "1. Ensure UDP port 51820 is open in firewall/router"
echo "2. Share Machine 1 IP ($MACHINE1_IP) with Machine 2"
echo "3. Set up Machine 2 using its setup.sh script"
echo "4. Test connectivity with: docker exec wireguard-server ping -c 4 10.8.0.2"
echo ""
echo "Useful Commands:"
echo "  View logs:           $COMPOSE_CMD logs -f"
echo "  Check WireGuard:     docker exec wireguard-server wg show"
echo "  Stop containers:     $COMPOSE_CMD down"
echo "  Restart containers:  $COMPOSE_CMD restart"
echo ""
