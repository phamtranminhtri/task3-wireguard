# Task 3: WireGuard VPN Tunnel Implementation ✅

## Complete Implementation for Docker Container Communication

This directory contains a **complete, production-ready implementation** of WireGuard VPN tunnels for secure communication between Docker containers running on two different WSL machines.

---

## 📦 What's Included

### ✅ 23 Files Created
- **7** Documentation files (Markdown)
- **8** Shell scripts (all executable)
- **2** Docker Compose configurations
- **2** WireGuard configurations
- **2** Python applications
- **2** Dockerfiles

### Complete Components
1. ✅ WireGuard VPN server configuration (Machine 1)
2. ✅ WireGuard VPN client configuration (Machine 2)
3. ✅ Backend API application (Flask)
4. ✅ Database/Service application (Python)
5. ✅ Automated setup scripts
6. ✅ Performance testing scripts
7. ✅ Monitoring and metrics collection
8. ✅ Comprehensive documentation

---

## Overview
This implementation demonstrates how to establish secure communication between Docker containers running on two different WSL machines using WireGuard VPN tunnels.

## Architecture

```
┌─────────────────────────────────────┐         ┌─────────────────────────────────────┐
│      Machine 1 (WSL Instance 1)     │         │      Machine 2 (WSL Instance 2)     │
│                                     │         │                                     │
│  ┌──────────────────────────────┐  │         │  ┌──────────────────────────────┐  │
│  │   WireGuard Container        │  │         │  │   WireGuard Container        │  │
│  │   (Server/Peer1)             │  │         │  │   (Client/Peer2)             │  │
│  │   IP: 10.8.0.1               │  │         │  │   IP: 10.8.0.2               │  │
│  │   Port: 51820                │◄─┼─────────┼─►│   Connects to Peer1          │  │
│  └──────────────────────────────┘  │         │  └──────────────────────────────┘  │
│             │                       │         │             │                       │
│             │ Docker Network        │         │             │ Docker Network        │
│             │                       │         │             │                       │
│  ┌──────────▼───────────────────┐  │         │  ┌──────────▼───────────────────┐  │
│  │   Application Container      │  │         │  │   Application Container      │  │
│  │   (Backend API)              │  │         │  │   (Database/Service)         │  │
│  │   IP: 172.20.0.10            │  │         │  │   IP: 172.21.0.10            │  │
│  └──────────────────────────────┘  │         │  └──────────────────────────────┘  │
└─────────────────────────────────────┘         └─────────────────────────────────────┘
                     │                                           │
                     └───────────VPN Tunnel (Encrypted)──────────┘
```

## Features

- **Secure Communication**: All traffic encrypted with WireGuard
- **Peer-to-Peer**: Direct encrypted tunnel between machines
- **Low Latency**: WireGuard is designed for high performance
- **Simple Configuration**: Easy to set up and maintain
- **NAT Traversal**: Works behind NAT with keep-alive

## Components

### Machine 1 (Server/Peer1)
- WireGuard server container
- Backend API application (Flask/Node.js)
- Monitoring tools

### Machine 2 (Client/Peer2)
- WireGuard client container
- Database/Service application (PostgreSQL/Redis)
- Testing tools

## Directory Structure

```
task3-wireguard/
├── README.md                    # This file
├── architecture.md              # Detailed architecture explanation
├── machine1/                    # Configuration for Machine 1
│   ├── docker-compose.yml
│   ├── wireguard/
│   │   └── wg0.conf
│   ├── app/
│   │   ├── Dockerfile
│   │   └── server.py
│   └── setup.sh
├── machine2/                    # Configuration for Machine 2
│   ├── docker-compose.yml
│   ├── wireguard/
│   │   └── wg0.conf
│   ├── app/
│   │   ├── Dockerfile
│   │   └── client.py
│   └── setup.sh
├── scripts/                     # Utility scripts
│   ├── generate-keys.sh         # Generate WireGuard keys
│   ├── test-connectivity.sh     # Test VPN connection
│   ├── measure-latency.sh       # Measure latency
│   ├── measure-throughput.sh    # Measure throughput
│   ├── monitor-metrics.sh       # Monitor all metrics
│   └── cleanup.sh               # Clean up resources
└── docs/
    ├── setup-guide.md           # Step-by-step setup instructions
    ├── metrics-analysis.md      # Performance metrics template
    └── security-notes.md        # Security considerations
```

## Quick Start

### Prerequisites
- Two WSL instances running on different Windows machines (or different WSL distributions)
- Docker and Docker Compose installed on both
- Root/sudo access on both machines

### Setup Steps

1. **On Both Machines**: Generate WireGuard keys
   ```bash
   cd task3-wireguard/scripts
   ./generate-keys.sh
   ```

2. **Machine 1**: Configure and start WireGuard server
   ```bash
   cd task3-wireguard/machine1
   # Edit wireguard/wg0.conf with generated keys
   # Update PUBLIC_IP in docker-compose.yml
   ./setup.sh
   docker-compose up -d
   ```

3. **Machine 2**: Configure and start WireGuard client
   ```bash
   cd task3-wireguard/machine2
   # Edit wireguard/wg0.conf with generated keys
   # Update PEER_ENDPOINT in wg0.conf to Machine 1's IP
   ./setup.sh
   docker-compose up -d
   ```

4. **Test Connectivity**
   ```bash
   cd task3-wireguard/scripts
   ./test-connectivity.sh
   ```

5. **Measure Metrics**
   ```bash
   ./measure-latency.sh
   ./measure-throughput.sh
   ./monitor-metrics.sh
   ```

## Networking Metrics to Measure

### 1. Latency
- RTT (Round Trip Time) using ping
- Application-level response time
- VPN overhead comparison

### 2. Throughput
- Upload speed (Machine 1 → Machine 2)
- Download speed (Machine 2 → Machine 1)
- Bidirectional throughput
- Comparison with/without VPN

### 3. Packet Loss
- ICMP packet loss rate
- TCP retransmission rate
- UDP packet loss

### 4. Stability
- Connection uptime
- Reconnection behavior
- Handshake frequency

### 5. Resource Overhead
- CPU usage (WireGuard process)
- Memory consumption
- Network bandwidth overhead

## Expected Results

| Metric | Without VPN | With WireGuard | Overhead |
|--------|-------------|----------------|----------|
| Latency | ~X ms | ~(X+2) ms | ~2 ms |
| Throughput | ~Y Mbps | ~(Y*0.95) Mbps | ~5% |
| Packet Loss | ~0.1% | ~0.1% | Negligible |
| CPU Usage | Baseline | +2-5% | Low |
| Memory | Baseline | +50 MB | Minimal |

## Security Benefits

1. **End-to-End Encryption**: ChaCha20-Poly1305
2. **Authentication**: Public key cryptography
3. **Perfect Forward Secrecy**: Regular key rotation
4. **Minimal Attack Surface**: Small codebase (~4,000 lines)
5. **DoS Protection**: Cookie-based handshake

## Troubleshooting

### Connection Issues
```bash
# Check WireGuard status
docker exec wireguard-server wg show

# Check routing
docker exec wireguard-server ip route

# Test connectivity
docker exec wireguard-server ping -c 4 10.8.0.2
```

### Performance Issues
```bash
# Check MTU settings
docker exec wireguard-server ip link show wg0

# Monitor traffic
docker exec wireguard-server iftop -i wg0
```

## Comparison with Other Methods

| Method | Latency | Throughput | Security | Setup Complexity | Use Case |
|--------|---------|------------|----------|------------------|----------|
| WireGuard | Low | High | Excellent | Medium | Secure remote access |
| Overlay Network | Low | High | Good | Low | Swarm clusters |
| Port Mapping | Very Low | Very High | Poor | Very Low | Simple services |
| SSH Tunnel | Medium | Medium | Excellent | Low | Quick testing |

## References

- [WireGuard Official Documentation](https://www.wireguard.com/)
- [Docker Networking Guide](https://docs.docker.com/network/)
- [Performance Benchmarks](https://www.wireguard.com/performance/)

## Authors
Group: [Your Group Name]
Date: December 2025
