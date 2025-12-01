# Performance Metrics Analysis Template

## WireGuard VPN Tunnel Performance Results

### Test Environment

**Date**: [Insert Date]  
**Group**: [Your Group Name]

#### Machine 1 (Server) Specifications
- **OS**: WSL2 - Ubuntu [version]
- **CPU**: [Your CPU]
- **RAM**: [Your RAM]
- **Network**: [Connection type]
- **IP Address**: [Machine 1 IP]

#### Machine 2 (Client) Specifications
- **OS**: WSL2 - Ubuntu [version]
- **CPU**: [Your CPU]
- **RAM**: [Your RAM]
- **Network**: [Connection type]
- **IP Address**: [Machine 2 IP]

---

## 1. Latency Measurements

### 1.1 ICMP Ping Test (100 packets)

| Metric | Value (ms) |
|--------|-----------|
| Minimum RTT | [fill in] |
| Average RTT | [fill in] |
| Maximum RTT | [fill in] |
| Std Deviation | [fill in] |
| Packet Loss | [fill in]% |

### 1.2 Variable Packet Size Latency

| Packet Size (bytes) | Average RTT (ms) |
|---------------------|------------------|
| 64 | [fill in] |
| 128 | [fill in] |
| 256 | [fill in] |
| 512 | [fill in] |
| 1024 | [fill in] |
| 1400 | [fill in] |

### 1.3 Latency Comparison

| Connection Type | Average Latency (ms) | Overhead |
|----------------|---------------------|----------|
| Direct Connection (baseline) | [fill in] | - |
| WireGuard VPN | [fill in] | [calculate] ms |

**Analysis**: 
[Write your analysis here - typical WireGuard overhead is 1-3ms]

---

## 2. Throughput Measurements

### 2.1 iperf3 TCP Throughput

| Direction | Throughput (Mbps) | Bandwidth Used |
|-----------|------------------|----------------|
| Machine 1 → Machine 2 | [fill in] | [fill in]% |
| Machine 2 → Machine 1 | [fill in] | [fill in]% |
| Bidirectional | [fill in] | [fill in]% |

### 2.2 iperf3 UDP Throughput

| Direction | Throughput (Mbps) | Packet Loss |
|-----------|------------------|-------------|
| Machine 1 → Machine 2 | [fill in] | [fill in]% |
| Machine 2 → Machine 1 | [fill in] | [fill in]% |

### 2.3 File Transfer Test

| File Size (MB) | Duration (s) | Throughput (Mbps) |
|---------------|--------------|------------------|
| 10 | [fill in] | [fill in] |
| 50 | [fill in] | [fill in] |
| 100 | [fill in] | [fill in] |

### 2.4 Throughput Comparison

| Connection Type | Throughput (Mbps) | Efficiency |
|----------------|------------------|-----------|
| Direct Connection | [fill in] | 100% |
| WireGuard VPN | [fill in] | [calculate]% |

**Overhead**: [calculate percentage difference]

**Analysis**:
[Write your analysis here - typical WireGuard throughput is 95-98% of baseline]

---

## 3. Packet Loss Analysis

### 3.1 Standard Conditions

| Test Duration | Packets Sent | Packets Lost | Loss Rate |
|--------------|--------------|--------------|-----------|
| 1 minute | [fill in] | [fill in] | [fill in]% |
| 5 minutes | [fill in] | [fill in] | [fill in]% |
| 10 minutes | [fill in] | [fill in] | [fill in]% |

### 3.2 Under Load Conditions

| Load Type | Packets Sent | Packets Lost | Loss Rate |
|-----------|--------------|--------------|-----------|
| Normal | [fill in] | [fill in] | [fill in]% |
| Heavy (5 concurrent streams) | [fill in] | [fill in] | [fill in]% |
| Maximum | [fill in] | [fill in] | [fill in]% |

**Analysis**:
[Discuss packet loss patterns and what might cause them]

---

## 4. Stability Measurements

### 4.1 Connection Uptime

| Metric | Value |
|--------|-------|
| Total Test Duration | [fill in] hours |
| Disconnections | [fill in] |
| Reconnection Time | [fill in] seconds |
| Uptime Percentage | [fill in]% |

### 4.2 Latency Stability Over Time

| Time Interval | Average RTT (ms) | Variance |
|--------------|-----------------|----------|
| 0-5 min | [fill in] | [fill in] |
| 5-10 min | [fill in] | [fill in] |
| 10-15 min | [fill in] | [fill in] |
| 15-20 min | [fill in] | [fill in] |
| 20-25 min | [fill in] | [fill in] |
| 25-30 min | [fill in] | [fill in] |

### 4.3 Handshake Statistics

| Metric | Value |
|--------|-------|
| Handshake Frequency | Every [fill in] seconds |
| Handshake Overhead | [fill in] ms |
| Failed Handshakes | [fill in] |

**Analysis**:
[Discuss connection stability - WireGuard is designed to maintain persistent connections]

---

## 5. Resource Overhead

### 5.1 CPU Usage

| Container | Baseline CPU % | VPN Active CPU % | Overhead |
|-----------|---------------|-----------------|----------|
| WireGuard Server | [fill in] | [fill in] | +[calculate]% |
| WireGuard Client | [fill in] | [fill in] | +[calculate]% |
| Backend API | [fill in] | [fill in] | +[calculate]% |
| Database Service | [fill in] | [fill in] | +[calculate]% |

### 5.2 Memory Usage

| Container | Memory Used (MB) | Memory % |
|-----------|-----------------|----------|
| WireGuard Server | [fill in] | [fill in] |
| WireGuard Client | [fill in] | [fill in] |
| Backend API | [fill in] | [fill in] |
| Database Service | [fill in] | [fill in] |

### 5.3 Network Interface Statistics

| Interface | RX Bytes | TX Bytes | Total Traffic |
|-----------|----------|----------|---------------|
| wg0 (VPN) | [fill in] GB | [fill in] GB | [fill in] GB |
| eth0 (Physical) | [fill in] GB | [fill in] GB | [fill in] GB |

**Encryption Overhead**: [calculate percentage]

**Analysis**:
[Discuss resource usage - WireGuard is very lightweight]

---

## 6. Comparison with Other Methods

### 6.1 Performance Comparison Table

| Method | Avg Latency (ms) | Throughput (Mbps) | Packet Loss % | CPU Overhead % | Setup Complexity |
|--------|-----------------|------------------|---------------|----------------|------------------|
| Direct Port Mapping | [fill in] | [fill in] | [fill in] | [fill in] | Low |
| WireGuard VPN | [fill in] | [fill in] | [fill in] | [fill in] | Medium |
| SSH Tunnel | [fill in] | [fill in] | [fill in] | [fill in] | Low |
| Docker Overlay | [fill in] | [fill in] | [fill in] | [fill in] | Low |

### 6.2 Security Comparison

| Method | Encryption | Authentication | Forward Secrecy | Security Rating |
|--------|------------|---------------|-----------------|-----------------|
| Direct Port Mapping | None | None | No | ⭐ |
| WireGuard VPN | ChaCha20-Poly1305 | Public Key | Yes | ⭐⭐⭐⭐⭐ |
| SSH Tunnel | AES-256 | Public Key | Yes | ⭐⭐⭐⭐⭐ |
| Docker Overlay | IPSec (optional) | Shared Secret | Optional | ⭐⭐⭐ |

---

## 7. Real-World Application Performance

### 7.1 HTTP API Response Times

| Endpoint | Requests | Avg Response Time (ms) | 95th Percentile | 99th Percentile |
|----------|----------|----------------------|----------------|-----------------|
| /health | [fill in] | [fill in] | [fill in] | [fill in] |
| /ping | [fill in] | [fill in] | [fill in] | [fill in] |
| /data (10KB) | [fill in] | [fill in] | [fill in] | [fill in] |
| /data (100KB) | [fill in] | [fill in] | [fill in] | [fill in] |

### 7.2 Application-Level Throughput

| Operation | Success Rate | Avg Duration (ms) |
|-----------|-------------|------------------|
| Database Query | [fill in]% | [fill in] |
| File Upload (1MB) | [fill in]% | [fill in] |
| File Download (1MB) | [fill in]% | [fill in] |

---

## 8. Key Findings

### Advantages of WireGuard VPN

1. **[Finding 1]**: [Description and data]
2. **[Finding 2]**: [Description and data]
3. **[Finding 3]**: [Description and data]

### Limitations Observed

1. **[Limitation 1]**: [Description and data]
2. **[Limitation 2]**: [Description and data]
3. **[Limitation 3]**: [Description and data]

### Best Use Cases

Based on our testing, WireGuard VPN is best suited for:

1. **[Use Case 1]**: [Explanation]
2. **[Use Case 2]**: [Explanation]
3. **[Use Case 3]**: [Explanation]

---

## 9. Conclusion

### Performance Summary

[Write 2-3 paragraphs summarizing overall performance]

### Comparison to Expected Values

| Metric | Expected | Actual | Difference |
|--------|----------|--------|------------|
| Latency Overhead | 1-3 ms | [fill in] ms | [calculate] |
| Throughput Efficiency | 95-98% | [fill in]% | [calculate] |
| Packet Loss | <0.1% | [fill in]% | [calculate] |
| CPU Overhead | 2-5% | [fill in]% | [calculate] |

### Recommendations

Based on our analysis:

1. **When to use WireGuard**: [Your recommendation]
2. **When to avoid WireGuard**: [Your recommendation]
3. **Optimization tips**: [Your suggestions]

---

## 10. Appendix

### Test Scripts Used

- `generate-keys.sh` - Key generation
- `test-connectivity.sh` - Connectivity verification
- `measure-latency.sh` - Latency measurements
- `measure-throughput.sh` - Throughput tests
- `monitor-metrics.sh` - Continuous monitoring

### Raw Data Files

- `results/latency_test_[timestamp].txt`
- `results/throughput_test_[timestamp].txt`
- `results/monitoring_[timestamp].txt`
- `results/monitoring_data_[timestamp].csv`

### Graphs and Visualizations

[Include screenshots or graphs of:]
- Latency over time
- Throughput measurements
- Resource usage
- WireGuard handshake statistics

---

**Report Generated**: [Date]  
**Group Members**: [Names]  
**Laboratory**: Docker Networking Deep Dive - Task 3
