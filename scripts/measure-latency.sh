#!/bin/bash

# Latency Measurement Script for WireGuard VPN
# Measures and compares latency with and without VPN

echo "============================================"
echo "WireGuard VPN Latency Measurement"
echo "============================================"
echo ""

# Determine which machine we're on
if docker ps | grep -q "wireguard-server"; then
    CONTAINER="wireguard-server"
    REMOTE_VPN_IP="10.8.0.2"
    MACHINE="Machine 1 (Server)"
elif docker ps | grep -q "wireguard-client"; then
    CONTAINER="wireguard-client"
    REMOTE_VPN_IP="10.8.0.1"
    MACHINE="Machine 2 (Client)"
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
RESULT_FILE="$RESULTS_DIR/latency_test_$TIMESTAMP.txt"

echo "Test Configuration:" | tee "$RESULT_FILE"
echo "  Date: $(date)" | tee -a "$RESULT_FILE"
echo "  Source: $MACHINE" | tee -a "$RESULT_FILE"
echo "  Target: $REMOTE_VPN_IP" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 1: ICMP Ping Latency (100 packets)" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Sending 100 ICMP packets..." | tee -a "$RESULT_FILE"
PING_OUTPUT=$(docker exec "$CONTAINER" ping -c 100 -i 0.2 "$REMOTE_VPN_IP" 2>&1)

echo "$PING_OUTPUT" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Extract statistics
MIN_RTT=$(echo "$PING_OUTPUT" | grep "min/avg/max" | awk -F'/' '{print $4}')
AVG_RTT=$(echo "$PING_OUTPUT" | grep "min/avg/max" | awk -F'/' '{print $5}')
MAX_RTT=$(echo "$PING_OUTPUT" | grep "min/avg/max" | awk -F'/' '{print $6}' | awk '{print $1}')
PACKET_LOSS=$(echo "$PING_OUTPUT" | grep "packet loss" | awk '{print $6}')

echo "Summary Statistics:" | tee -a "$RESULT_FILE"
echo "  Minimum RTT: ${MIN_RTT} ms" | tee -a "$RESULT_FILE"
echo "  Average RTT: ${AVG_RTT} ms" | tee -a "$RESULT_FILE"
echo "  Maximum RTT: ${MAX_RTT} ms" | tee -a "$RESULT_FILE"
echo "  Packet Loss: ${PACKET_LOSS}" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 2: Variable Packet Size Latency" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

for SIZE in 64 128 256 512 1024 1400; do
    echo "Testing with packet size: $SIZE bytes" | tee -a "$RESULT_FILE"
    PING_SIZE=$(docker exec "$CONTAINER" ping -c 20 -s $SIZE "$REMOTE_VPN_IP" 2>&1 | grep "min/avg/max" | awk -F'/' '{print $5}')
    echo "  Average RTT: ${PING_SIZE} ms" | tee -a "$RESULT_FILE"
done

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 3: TCP Connection Latency (HTTP)" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Test application-level latency if app is running
if docker ps | grep -q "backend-api\|database-service"; then
    echo "Testing HTTP connection latency..." | tee -a "$RESULT_FILE"
    
    # Perform multiple HTTP requests and measure time
    for i in {1..10}; do
        docker exec "$CONTAINER" sh -c "time wget -q -O - http://$REMOTE_VPN_IP:5000 2>&1" 2>/dev/null || true
    done | grep "real" | tee -a "$RESULT_FILE"
else
    echo "Application containers not running - skipping HTTP test" | tee -a "$RESULT_FILE"
fi

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 4: Latency Under Load" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Testing latency with concurrent connections..." | tee -a "$RESULT_FILE"

# Start background pings
for i in {1..5}; do
    docker exec "$CONTAINER" ping -c 20 -i 0.1 "$REMOTE_VPN_IP" > /tmp/ping_load_$i.txt 2>&1 &
done

# Wait for all to complete
wait

# Aggregate results
echo "Results from 5 concurrent ping streams:" | tee -a "$RESULT_FILE"
for i in {1..5}; do
    AVG=$(grep "min/avg/max" /tmp/ping_load_$i.txt | awk -F'/' '{print $5}')
    echo "  Stream $i Average RTT: ${AVG} ms" | tee -a "$RESULT_FILE"
done

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Test 5: Latency Stability Over Time" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Measuring latency every 5 seconds for 1 minute..." | tee -a "$RESULT_FILE"

for i in {1..12}; do
    CURRENT_RTT=$(docker exec "$CONTAINER" ping -c 5 "$REMOTE_VPN_IP" 2>&1 | grep "min/avg/max" | awk -F'/' '{print $5}')
    echo "  Measurement $i ($(($i * 5))s): ${CURRENT_RTT} ms" | tee -a "$RESULT_FILE"
    sleep 5
done

echo "" | tee -a "$RESULT_FILE"

echo "============================================" | tee -a "$RESULT_FILE"
echo "Final Summary" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"
echo "Standard Ping Test:" | tee -a "$RESULT_FILE"
echo "  Average Latency: ${AVG_RTT} ms" | tee -a "$RESULT_FILE"
echo "  Packet Loss: ${PACKET_LOSS}" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"
echo "WireGuard VPN Overhead:" | tee -a "$RESULT_FILE"
echo "  Typical VPN overhead is 1-3ms" | tee -a "$RESULT_FILE"
echo "  Your measured average: ${AVG_RTT} ms" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"
echo "Full results saved to: $RESULT_FILE" | tee -a "$RESULT_FILE"
echo ""

# Generate CSV for graphing
CSV_FILE="$RESULTS_DIR/latency_summary.csv"
if [ ! -f "$CSV_FILE" ]; then
    echo "Timestamp,Machine,Min_RTT_ms,Avg_RTT_ms,Max_RTT_ms,Packet_Loss" > "$CSV_FILE"
fi
echo "$TIMESTAMP,$MACHINE,$MIN_RTT,$AVG_RTT,$MAX_RTT,$PACKET_LOSS" >> "$CSV_FILE"

echo "CSV data appended to: $CSV_FILE"
echo ""
