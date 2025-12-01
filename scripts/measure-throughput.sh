#!/bin/bash

# Throughput Measurement Script for WireGuard VPN
# Measures bandwidth and data transfer rates

echo "============================================"
echo "WireGuard VPN Throughput Measurement"
echo "============================================"
echo ""

# Determine which machine we're on
if docker ps | grep -q "wireguard-server"; then
    CONTAINER="wireguard-server"
    REMOTE_VPN_IP="10.8.0.2"
    MACHINE="Machine 1 (Server)"
    MODE="server"
elif docker ps | grep -q "wireguard-client"; then
    CONTAINER="wireguard-client"
    REMOTE_VPN_IP="10.8.0.1"
    MACHINE="Machine 2 (Client)"
    MODE="client"
else
    echo "Error: WireGuard container not found!"
    exit 1
fi

echo "Running from: $MACHINE"
echo "Target VPN IP: $REMOTE_VPN_IP"
echo ""

# Create results directory
RESULTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../results"
mkdir -p "$RESULTS_DIR"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULT_FILE="$RESULTS_DIR/throughput_test_$TIMESTAMP.txt"

echo "Test Configuration:" | tee "$RESULT_FILE"
echo "  Date: $(date)" | tee -a "$RESULT_FILE"
echo "  Source: $MACHINE" | tee -a "$RESULT_FILE"
echo "  Target: $REMOTE_VPN_IP" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 1: iperf3 Throughput Test" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Check if iperf3 is available
if ! docker exec "$CONTAINER" which iperf3 > /dev/null 2>&1; then
    echo "Installing iperf3..." | tee -a "$RESULT_FILE"
    docker exec "$CONTAINER" sh -c "apk add --no-cache iperf3 2>/dev/null || apt-get update && apt-get install -y iperf3 2>/dev/null" || echo "Could not install iperf3"
fi

if [ "$MODE" = "server" ]; then
    echo "NOTE: For iperf3 test, you need to:" | tee -a "$RESULT_FILE"
    echo "  1. On Machine 2, run: docker exec wireguard-client iperf3 -s" | tee -a "$RESULT_FILE"
    echo "  2. Then run this script again" | tee -a "$RESULT_FILE"
    echo "" | tee -a "$RESULT_FILE"
    
    read -p "Is iperf3 server running on Machine 2? (y/n): " answer
    if [ "$answer" = "y" ]; then
        echo "Running iperf3 client test..." | tee -a "$RESULT_FILE"
        docker exec "$CONTAINER" iperf3 -c "$REMOTE_VPN_IP" -t 30 -i 5 2>&1 | tee -a "$RESULT_FILE"
    else
        echo "Skipping iperf3 test" | tee -a "$RESULT_FILE"
    fi
else
    echo "Starting iperf3 server on this machine..." | tee -a "$RESULT_FILE"
    echo "Run the throughput test from Machine 1 to complete this test" | tee -a "$RESULT_FILE"
    docker exec -d "$CONTAINER" iperf3 -s
fi

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 2: File Transfer Throughput (dd + nc)" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Test file transfer speed
TEST_SIZES=(10 50 100)  # MB

for SIZE in "${TEST_SIZES[@]}"; do
    echo "Testing ${SIZE}MB file transfer..." | tee -a "$RESULT_FILE"
    
    if [ "$MODE" = "server" ]; then
        # Create test file and send
        START_TIME=$(date +%s.%N)
        docker exec "$CONTAINER" sh -c "dd if=/dev/zero bs=1M count=$SIZE 2>/dev/null | nc -w 3 $REMOTE_VPN_IP 9999" 2>/dev/null || echo "Transfer failed (ensure receiver is listening)"
        END_TIME=$(date +%s.%N)
        
        DURATION=$(echo "$END_TIME - $START_TIME" | bc)
        THROUGHPUT=$(echo "scale=2; $SIZE * 8 / $DURATION" | bc)
        
        echo "  Size: ${SIZE} MB" | tee -a "$RESULT_FILE"
        echo "  Duration: ${DURATION} seconds" | tee -a "$RESULT_FILE"
        echo "  Throughput: ${THROUGHPUT} Mbps" | tee -a "$RESULT_FILE"
    else
        echo "  Waiting to receive ${SIZE}MB from Machine 1..." | tee -a "$RESULT_FILE"
        docker exec -d "$CONTAINER" sh -c "nc -l -p 9999 > /dev/null"
    fi
    
    sleep 2
done

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 3: HTTP Download Speed" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Test HTTP download speed if app is running
if docker ps | grep -q "backend-api"; then
    echo "Testing HTTP download speed..." | tee -a "$RESULT_FILE"
    
    # Create a test file to download
    docker exec backend-api sh -c "dd if=/dev/zero of=/tmp/testfile bs=1M count=50 2>/dev/null"
    
    # Measure download time
    for i in {1..5}; do
        START=$(date +%s.%N)
        docker exec "$CONTAINER" wget -q -O /dev/null "http://$REMOTE_VPN_IP:5000/testfile" 2>/dev/null || echo "HTTP test failed"
        END=$(date +%s.%N)
        DURATION=$(echo "$END - $START" | bc)
        SPEED=$(echo "scale=2; 50 * 8 / $DURATION" | bc)
        echo "  Test $i: ${SPEED} Mbps (${DURATION}s)" | tee -a "$RESULT_FILE"
    done
else
    echo "Application not running - skipping HTTP test" | tee -a "$RESULT_FILE"
fi

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 4: Bidirectional Throughput" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Testing simultaneous bidirectional transfer..." | tee -a "$RESULT_FILE"

if command -v iperf3 &> /dev/null; then
    echo "Running bidirectional iperf3 test (if server available)..." | tee -a "$RESULT_FILE"
    docker exec "$CONTAINER" iperf3 -c "$REMOTE_VPN_IP" -t 10 -d 2>&1 | tee -a "$RESULT_FILE" || echo "Bidirectional test requires iperf3 server"
else
    echo "iperf3 not available for bidirectional test" | tee -a "$RESULT_FILE"
fi

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 5: UDP Throughput" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Testing UDP throughput..." | tee -a "$RESULT_FILE"

if [ "$MODE" = "server" ]; then
    echo "Running UDP bandwidth test..." | tee -a "$RESULT_FILE"
    docker exec "$CONTAINER" iperf3 -c "$REMOTE_VPN_IP" -u -b 100M -t 10 2>&1 | tee -a "$RESULT_FILE" || echo "UDP test requires iperf3 server"
fi

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 6: Network Interface Statistics" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "WireGuard interface statistics:" | tee -a "$RESULT_FILE"
docker exec "$CONTAINER" wg show wg0 transfer 2>/dev/null | tee -a "$RESULT_FILE"

echo "" | tee -a "$RESULT_FILE"
echo "Network interface statistics:" | tee -a "$RESULT_FILE"
docker exec "$CONTAINER" cat /sys/class/net/wg0/statistics/rx_bytes 2>/dev/null | xargs -I {} echo "  RX Bytes: {}" | tee -a "$RESULT_FILE"
docker exec "$CONTAINER" cat /sys/class/net/wg0/statistics/tx_bytes 2>/dev/null | xargs -I {} echo "  TX Bytes: {}" | tee -a "$RESULT_FILE"

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 7: Throughput Under Different MTU Sizes" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Current MTU
CURRENT_MTU=$(docker exec "$CONTAINER" ip link show wg0 2>/dev/null | grep mtu | awk '{print $5}')
echo "Current MTU: $CURRENT_MTU" | tee -a "$RESULT_FILE"

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Final Summary" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Throughput Test completed!" | tee -a "$RESULT_FILE"
echo "Full results saved to: $RESULT_FILE" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Recommendations for accurate testing:" | tee -a "$RESULT_FILE"
echo "  1. Use iperf3 for the most accurate measurements" | tee -a "$RESULT_FILE"
echo "  2. Run tests multiple times and average the results" | tee -a "$RESULT_FILE"
echo "  3. Ensure no other network activity during tests" | tee -a "$RESULT_FILE"
echo "  4. Test both directions (Machine 1→2 and Machine 2→1)" | tee -a "$RESULT_FILE"
echo "  5. Compare with non-VPN baseline for overhead calculation" | tee -a "$RESULT_FILE"
echo ""
