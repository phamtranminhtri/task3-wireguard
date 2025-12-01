#!/bin/bash

# Comprehensive Monitoring Script for WireGuard VPN
# Monitors all metrics: latency, throughput, packet loss, stability, resource usage

echo "============================================"
echo "WireGuard VPN Comprehensive Monitoring"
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

echo "Monitoring from: $MACHINE"
echo "Target VPN IP: $REMOTE_VPN_IP"
echo ""

# Create results directory
RESULTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../results"
mkdir -p "$RESULTS_DIR"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULT_FILE="$RESULTS_DIR/monitoring_$TIMESTAMP.txt"
CSV_FILE="$RESULTS_DIR/monitoring_data_$TIMESTAMP.csv"

# Duration in seconds (default 5 minutes)
DURATION=${1:-300}
INTERVAL=5

echo "Monitoring Configuration:" | tee "$RESULT_FILE"
echo "  Date: $(date)" | tee -a "$RESULT_FILE"
echo "  Duration: ${DURATION} seconds" | tee -a "$RESULT_FILE"
echo "  Interval: ${INTERVAL} seconds" | tee -a "$RESULT_FILE"
echo "  Machine: $MACHINE" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# CSV Header
echo "Timestamp,Iteration,Latency_ms,Packet_Loss_%,RX_Bytes,TX_Bytes,CPU_%,Memory_MB,Handshake_Seconds_Ago" > "$CSV_FILE"

echo "Starting continuous monitoring (Ctrl+C to stop)..."
echo "Real-time data will be displayed and saved to: $RESULT_FILE"
echo ""

# Function to get container stats
get_container_stats() {
    docker stats "$CONTAINER" --no-stream --format "{{.CPUPerc}},{{.MemUsage}}" 2>/dev/null
}

# Function to get network bytes
get_network_stats() {
    RX=$(docker exec "$CONTAINER" cat /sys/class/net/wg0/statistics/rx_bytes 2>/dev/null || echo "0")
    TX=$(docker exec "$CONTAINER" cat /sys/class/net/wg0/statistics/tx_bytes 2>/dev/null || echo "0")
    echo "$RX,$TX"
}

# Function to get handshake time
get_handshake_age() {
    docker exec "$CONTAINER" wg show wg0 latest-handshakes 2>/dev/null | awk '{print $2}' | head -1
}

# Initialize counters
ITERATION=0
END_TIME=$(($(date +%s) + DURATION))

echo "Time,Latency(ms),Loss(%),RX(MB),TX(MB),CPU(%),Mem(MB),Status" | tee -a "$RESULT_FILE"
echo "─────────────────────────────────────────────────────────────────" | tee -a "$RESULT_FILE"

# Store initial values
INITIAL_STATS=$(get_network_stats)
INITIAL_RX=$(echo "$INITIAL_STATS" | cut -d',' -f1)
INITIAL_TX=$(echo "$INITIAL_STATS" | cut -d',' -f2)

while [ $(date +%s) -lt $END_TIME ]; do
    ITERATION=$((ITERATION + 1))
    CURRENT_TIME=$(date +%H:%M:%S)
    
    # Measure latency
    PING_RESULT=$(docker exec "$CONTAINER" ping -c 5 -W 2 "$REMOTE_VPN_IP" 2>&1)
    
    if echo "$PING_RESULT" | grep -q "min/avg/max"; then
        LATENCY=$(echo "$PING_RESULT" | grep "min/avg/max" | awk -F'/' '{print $5}')
        PACKET_LOSS=$(echo "$PING_RESULT" | grep "packet loss" | awk '{print $6}' | tr -d '%')
        STATUS="OK"
    else
        LATENCY="N/A"
        PACKET_LOSS="100"
        STATUS="FAIL"
    fi
    
    # Get network statistics
    NET_STATS=$(get_network_stats)
    CURRENT_RX=$(echo "$NET_STATS" | cut -d',' -f1)
    CURRENT_TX=$(echo "$NET_STATS" | cut -d',' -f2)
    
    # Calculate throughput (in MB)
    RX_MB=$(echo "scale=2; ($CURRENT_RX - $INITIAL_RX) / 1048576" | bc)
    TX_MB=$(echo "scale=2; ($CURRENT_TX - $INITIAL_TX) / 1048576" | bc)
    
    # Get container resource usage
    STATS=$(get_container_stats)
    CPU=$(echo "$STATS" | cut -d',' -f1 | tr -d '%')
    MEMORY=$(echo "$STATS" | cut -d',' -f2 | grep -oP '\d+\.\d+' | head -1)
    
    # Get handshake age
    HANDSHAKE_TIME=$(get_handshake_age)
    if [ -n "$HANDSHAKE_TIME" ] && [ "$HANDSHAKE_TIME" != "0" ]; then
        CURRENT_TIMESTAMP=$(date +%s)
        HANDSHAKE_AGE=$((CURRENT_TIMESTAMP - HANDSHAKE_TIME))
    else
        HANDSHAKE_AGE="N/A"
    fi
    
    # Display results
    printf "%s,%s,%s,%s,%s,%s,%s,%s\n" \
        "$CURRENT_TIME" "$LATENCY" "$PACKET_LOSS" \
        "$RX_MB" "$TX_MB" "$CPU" "$MEMORY" "$STATUS" | tee -a "$RESULT_FILE"
    
    # Save to CSV
    echo "$CURRENT_TIME,$ITERATION,$LATENCY,$PACKET_LOSS,$CURRENT_RX,$CURRENT_TX,$CPU,$MEMORY,$HANDSHAKE_AGE" >> "$CSV_FILE"
    
    # Wait for next iteration
    sleep $INTERVAL
done

echo "" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "Monitoring Complete - Final Statistics" | tee -a "$RESULT_FILE"
echo "============================================" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

# Calculate final statistics
TOTAL_RX_MB=$(echo "scale=2; $CURRENT_RX / 1048576" | bc)
TOTAL_TX_MB=$(echo "scale=2; $CURRENT_TX / 1048576" | bc)

echo "Network Statistics:" | tee -a "$RESULT_FILE"
echo "  Total RX: ${TOTAL_RX_MB} MB" | tee -a "$RESULT_FILE"
echo "  Total TX: ${TOTAL_TX_MB} MB" | tee -a "$RESULT_FILE"
echo "  Total Data: $(echo "$TOTAL_RX_MB + $TOTAL_TX_MB" | bc) MB" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "WireGuard Status:" | tee -a "$RESULT_FILE"
docker exec "$CONTAINER" wg show 2>/dev/null | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Container Resource Usage:" | tee -a "$RESULT_FILE"
docker stats "$CONTAINER" --no-stream | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "Results saved to:" | tee -a "$RESULT_FILE"
echo "  Detailed log: $RESULT_FILE" | tee -a "$RESULT_FILE"
echo "  CSV data: $CSV_FILE" | tee -a "$RESULT_FILE"
echo "" | tee -a "$RESULT_FILE"

echo "To visualize the data:" | tee -a "$RESULT_FILE"
echo "  Import $CSV_FILE into Excel, Python, or Grafana" | tee -a "$RESULT_FILE"
echo ""
