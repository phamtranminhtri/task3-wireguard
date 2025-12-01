# WireGuard VPN Architecture Documentation

## System Architecture

### High-Level Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        WireGuard VPN Tunnel Architecture                     │
└─────────────────────────────────────────────────────────────────────────────┘

Windows Host 1 (WSL2)                           Windows Host 2 (WSL2)
┌───────────────────────────────┐              ┌───────────────────────────────┐
│ WSL Instance 1                │              │ WSL Instance 2                │
│ ┌───────────────────────────┐ │              │ ┌───────────────────────────┐ │
│ │ Machine 1 (Server)        │ │              │ │ Machine 2 (Client)        │ │
│ │                           │ │              │ │                           │ │
│ │ ┌─────────────────────┐   │ │              │ │ ┌─────────────────────┐   │ │
│ │ │ WireGuard Container │   │ │◄────VPN─────►│ │ │ WireGuard Container │   │ │
│ │ │  (Server/Peer1)     │   │ │  Encrypted   │ │ │  (Client/Peer2)     │   │ │
│ │ │                     │   │ │    Tunnel    │ │ │                     │   │ │
│ │ │ VPN IP: 10.8.0.1    │   │ │   Port 51820 │ │ │ VPN IP: 10.8.0.2    │   │ │
│ │ │ Interface: wg0      │   │ │     UDP      │ │ │ Interface: wg0      │   │ │
│ │ └─────────┬───────────┘   │ │              │ │ └─────────┬───────────┘   │ │
│ │           │               │ │              │ │           │               │ │
│ │           │ Docker        │ │              │ │           │ Docker        │ │
│ │           │ Network       │ │              │ │           │ Network       │ │
│ │           │ Bridge        │ │              │ │           │ Bridge        │ │
│ │           │ 172.20.0.0/24 │ │              │ │           │ 172.21.0.0/24 │ │
│ │           │               │ │              │ │           │               │ │
│ │ ┌─────────▼───────────┐   │ │              │ │ ┌─────────▼───────────┐   │ │
│ │ │ Backend API         │   │ │              │ │ │ Database Service    │   │ │
│ │ │ Container           │   │ │              │ │ │ Container           │   │ │
│ │ │                     │   │ │              │ │ │                     │   │ │
│ │ │ IP: 172.20.0.10     │   │ │              │ │ │ IP: 172.21.0.10     │   │ │
│ │ │ Port: 5000          │   │ │              │ │ │ Port: 6379          │   │ │
│ │ │ (Flask API)         │   │ │              │ │ │ (Python Service)    │   │ │
│ │ └─────────────────────┘   │ │              │ │ └─────────────────────┘   │ │
│ │                           │ │              │ │                           │ │
│ │ ┌─────────────────────┐   │ │              │ │ ┌─────────────────────┐   │ │
│ │ │ Monitoring          │   │ │              │ │ │ Monitoring          │   │ │
│ │ │ Container           │   │ │              │ │ │ Container           │   │ │
│ │ │ (netshoot)          │   │ │              │ │ │ (netshoot)          │   │ │
│ │ │ IP: 172.20.0.20     │   │ │              │ │ │ IP: 172.21.0.20     │   │ │
│ │ └─────────────────────┘   │ │              │ │ └─────────────────────┘   │ │
│ └───────────────────────────┘ │              │ └───────────────────────────┘ │
│                               │              │                               │
│ Host Network: eth0            │              │ Host Network: eth0            │
│ IP: 172.x.x.x (Dynamic)       │              │ IP: 172.y.y.y (Dynamic)       │
└───────────────────────────────┘              └───────────────────────────────┘
```

---

## Network Flow

### 1. Container-to-Container Communication Flow

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ Step-by-Step Communication: Backend API → Database Service                   │
└──────────────────────────────────────────────────────────────────────────────┘

Step 1: Backend API sends request
    backend-api (172.20.0.10) → local bridge → wireguard-server (172.20.0.5)

Step 2: WireGuard encryption
    wireguard-server: Encrypt packet using ChaCha20-Poly1305
    Source: 172.20.0.10 → VPN Translation: 10.8.0.1
    Destination: 172.21.0.10 → VPN Translation: 10.8.0.2

Step 3: Tunnel transmission
    Machine 1 eth0 → Internet/Network → Machine 2 eth0
    UDP packet to port 51820 (encrypted payload)

Step 4: WireGuard decryption
    wireguard-client: Decrypt packet
    Verify authentication, check allowed IPs

Step 5: Route to destination
    wireguard-client (172.21.0.5) → local bridge → database-service (172.21.0.10)

Step 6: Response (reverse flow)
    database-service → wireguard-client → Encrypt → 
    UDP to Machine 1 → wireguard-server → Decrypt → backend-api
```

---

## Component Details

### 1. WireGuard Server (Machine 1)

**Container**: `linuxserver/wireguard:latest`

**Configuration**:
```ini
[Interface]
PrivateKey = <machine1-private-key>
Address = 10.8.0.1/24
ListenPort = 51820

[Peer]
PublicKey = <machine2-public-key>
AllowedIPs = 10.8.0.2/32, 172.21.0.0/24
PersistentKeepalive = 25
```

**Capabilities**:
- `NET_ADMIN`: Create/manage network interfaces
- `SYS_MODULE`: Load kernel modules

**Network Settings**:
- IP Forwarding: Enabled
- NAT/Masquerading: Configured via iptables

**Purpose**:
- Accept VPN connections from peers
- Encrypt/decrypt traffic
- Route traffic to/from local containers
- Maintain persistent tunnel

---

### 2. WireGuard Client (Machine 2)

**Container**: `linuxserver/wireguard:latest`

**Configuration**:
```ini
[Interface]
PrivateKey = <machine2-private-key>
Address = 10.8.0.2/24

[Peer]
PublicKey = <machine1-public-key>
Endpoint = <machine1-ip>:51820
AllowedIPs = 10.8.0.1/32, 172.20.0.0/24
PersistentKeepalive = 25
```

**Purpose**:
- Connect to VPN server
- Encrypt/decrypt traffic
- Route traffic to/from local containers
- Maintain connection with keepalives

---

### 3. Backend API (Machine 1)

**Container**: Custom Python Flask application

**Technology Stack**:
- Python 3.11
- Flask web framework
- flask-cors for cross-origin requests

**Endpoints**:
- `/` - Service information
- `/health` - Health check
- `/info` - System information
- `/ping` - Connectivity test
- `/echo` - Echo service (POST)
- `/stats` - Request statistics
- `/data` - Sample data with configurable size
- `/testfile` - File download for throughput testing

**Purpose**:
- Demonstrate application-level communication
- Provide test endpoints for metrics
- Track connection statistics

---

### 4. Database Service (Machine 2)

**Container**: Custom Python service

**Features**:
- TCP server on port 6379
- Periodic health checks to backend
- Latency measurement
- Data transfer testing
- Connection statistics

**Purpose**:
- Act as remote service/database
- Test bi-directional communication
- Demonstrate real-world application

---

### 5. Monitoring Containers

**Container**: `nicolaka/netshoot`

**Tools Included**:
- tcpdump (packet capture)
- iperf3 (bandwidth testing)
- netcat (connectivity testing)
- curl/wget (HTTP testing)
- Various network utilities

**Purpose**:
- Network troubleshooting
- Performance testing
- Packet analysis
- Connectivity verification

---

## Network Architecture

### IP Address Scheme

| Component | Network | IP Address | Purpose |
|-----------|---------|------------|---------|
| WireGuard VPN | 10.8.0.0/24 | - | Tunnel network |
| WG Server | 10.8.0.0/24 | 10.8.0.1 | Machine 1 VPN endpoint |
| WG Client | 10.8.0.0/24 | 10.8.0.2 | Machine 2 VPN endpoint |
| Machine 1 Docker | 172.20.0.0/24 | - | Container network |
| WG Server Container | 172.20.0.0/24 | 172.20.0.5 | Server in Docker |
| Backend API | 172.20.0.0/24 | 172.20.0.10 | Application |
| Monitoring M1 | 172.20.0.0/24 | 172.20.0.20 | Tools |
| Machine 2 Docker | 172.21.0.0/24 | - | Container network |
| WG Client Container | 172.21.0.0/24 | 172.21.0.5 | Client in Docker |
| Database Service | 172.21.0.0/24 | 172.21.0.10 | Application |
| Monitoring M2 | 172.21.0.0/24 | 172.21.0.20 | Tools |

### Routing Tables

**Machine 1 WireGuard Container**:
```
10.8.0.0/24 dev wg0 scope link
10.8.0.2 via wg0 (peer)
172.21.0.0/24 via wg0 (peer's container network)
172.20.0.0/24 via docker0 (local containers)
```

**Machine 2 WireGuard Container**:
```
10.8.0.0/24 dev wg0 scope link
10.8.0.1 via wg0 (peer)
172.20.0.0/24 via wg0 (peer's container network)
172.21.0.0/24 via docker0 (local containers)
```

---

## Security Architecture

### Encryption Stack

```
┌───────────────────────────────────────────────┐
│ Application Layer (HTTP, Custom Protocols)    │
├───────────────────────────────────────────────┤
│ Transport Layer (TCP/UDP)                     │
├───────────────────────────────────────────────┤
│ ┌─────────────────────────────────────────┐   │
│ │ WireGuard Encryption Layer              │   │
│ │ - ChaCha20-Poly1305 AEAD                │   │
│ │ - Curve25519 Key Exchange               │   │
│ │ - BLAKE2s Hashing                       │   │
│ │ - Noise Protocol Framework              │   │
│ └─────────────────────────────────────────┘   │
├───────────────────────────────────────────────┤
│ Network Layer (IP)                            │
├───────────────────────────────────────────────┤
│ Data Link Layer (Ethernet)                    │
└───────────────────────────────────────────────┘
```

### Authentication Flow

```
1. Peer Discovery
   Machine 2 → UDP:51820 → Machine 1

2. Initiator (Machine 2)
   - Generate ephemeral key pair
   - Send handshake initiation
   - Include: Public key, Timestamp, MAC

3. Responder (Machine 1)
   - Verify initiator's public key (known peer?)
   - Generate ephemeral key pair
   - Send handshake response
   - Include: Public key, Timestamp, MAC

4. Key Derivation
   - Both sides derive shared session keys
   - Use Curve25519 ECDH
   - Apply HKDF for key expansion

5. Data Exchange
   - Encrypt with ChaCha20-Poly1305
   - Authenticate with Poly1305 MAC
   - Include message counter (anti-replay)

6. Key Rotation
   - Rekey every 2 minutes
   - Rehandshake every 2 minutes of inactivity
   - Perfect forward secrecy maintained
```

---

## Performance Characteristics

### Expected Overhead

| Metric | Baseline | With WireGuard | Overhead |
|--------|----------|----------------|----------|
| Latency | X ms | X + 1-3 ms | 1-3 ms |
| Throughput | Y Mbps | Y × 0.95-0.98 | 2-5% |
| CPU Usage | Z% | Z + 2-5% | 2-5% |
| Memory | M MB | M + 50 MB | ~50 MB |

### Optimization Factors

**Factors Affecting Performance**:
1. **MTU Size**: Default 1420 bytes (accounts for WireGuard overhead)
2. **CPU**: ChaCha20 performs better on CPUs without AES-NI
3. **Network Quality**: Packet loss affects retransmission overhead
4. **Keepalive Interval**: Balance between reliability and overhead

**Tuning Options**:
```ini
# Adjust MTU for your network
MTU = 1420  # Standard
MTU = 1280  # Conservative (for problematic networks)
MTU = 1500  # Aggressive (requires careful testing)

# Adjust keepalive
PersistentKeepalive = 25  # Standard (25 seconds)
PersistentKeepalive = 10  # More frequent (better NAT traversal)
PersistentKeepalive = 0   # Disabled (manual keep-alive only)
```

---

## Scalability

### Adding More Peers

**To add Machine 3** (multi-peer topology):

1. Generate keys for Machine 3
2. Add peer section to Machine 1's config:
```ini
[Peer]
PublicKey = <machine3-public-key>
AllowedIPs = 10.8.0.3/32, 172.22.0.0/24
PersistentKeepalive = 25
```

3. Configure Machine 3 as client (similar to Machine 2)

### Hub-and-Spoke vs Mesh

**Hub-and-Spoke** (Current Implementation):
- Machine 1 = Hub
- Machine 2, 3, 4... = Spokes
- Spokes communicate via hub
- Simpler to manage
- Hub is single point of failure

**Full Mesh**:
- Each machine peers with every other machine
- Direct peer-to-peer communication
- No single point of failure
- More complex configuration
- N*(N-1)/2 peer connections needed

---

## Deployment Considerations

### Production Readiness

**What's Included** (Development/Testing):
- ✅ Basic configuration
- ✅ Container orchestration
- ✅ Testing scripts
- ✅ Monitoring tools

**Additional Requirements for Production**:
- ⚠️ High availability (multiple WireGuard instances)
- ⚠️ Load balancing
- ⚠️ Automated key rotation
- ⚠️ Centralized logging (ELK stack, Loki)
- ⚠️ Metrics collection (Prometheus)
- ⚠️ Alerting (Grafana alerts)
- ⚠️ Backup and disaster recovery
- ⚠️ Secrets management (Vault, AWS Secrets Manager)

### High Availability Architecture

```
           Load Balancer
                 │
        ┌────────┴────────┐
        │                 │
   WireGuard-1       WireGuard-2
   (Primary)         (Secondary)
        │                 │
        └────────┬────────┘
                 │
          Application Tier
```

---

## Comparison with Alternatives

### vs. Docker Overlay Network

| Aspect | WireGuard | Docker Overlay |
|--------|-----------|----------------|
| Setup | Medium complexity | Easy (Swarm mode) |
| Security | Excellent (encrypted) | Good (optional encryption) |
| Performance | High | High |
| Cross-platform | Yes | Docker only |
| Use case | Any network setup | Swarm clusters |

### vs. SSH Tunnel

| Aspect | WireGuard | SSH Tunnel |
|--------|-----------|------------|
| Performance | Excellent | Good |
| Setup | Medium | Easy |
| Overhead | Low (~2ms) | Medium (~5-10ms) |
| Persistent | Yes | Requires management |
| Use case | Permanent VPN | Quick testing |

### vs. IPSec/StrongSwan

| Aspect | WireGuard | IPSec |
|--------|-----------|-------|
| Configuration | Simple | Complex |
| Performance | Excellent | Good |
| Code size | ~4K lines | ~400K lines |
| Security | Modern | Proven |
| Use case | Modern deployments | Enterprise/legacy |

---

## Troubleshooting Architecture

### Common Issues and Solutions

**Issue 1: No handshake**
```
Check:
1. Firewall allows UDP 51820
2. Public keys match
3. Endpoint IP is correct
4. Network connectivity exists
```

**Issue 2: High latency**
```
Check:
1. Network quality (ping without VPN)
2. MTU size (try 1280)
3. CPU load on both sides
4. Routing efficiency
```

**Issue 3: Connection drops**
```
Check:
1. NAT timeout (increase keepalive frequency)
2. Network stability
3. Container resource limits
4. Kernel modules loaded
```

---

## Monitoring Points

### Key Metrics to Monitor

1. **Tunnel Status**
   - Handshake time
   - Last successful handshake
   - Transfer bytes (RX/TX)

2. **Performance**
   - Latency (avg, min, max)
   - Throughput
   - Packet loss rate

3. **Security**
   - Failed handshakes
   - Unknown peers
   - Key rotation events

4. **Resources**
   - CPU usage
   - Memory usage
   - Network bandwidth

---

## Conclusion

This architecture provides:
- ✅ Secure encrypted communication
- ✅ Good performance (low overhead)
- ✅ Scalable design
- ✅ Modern cryptography
- ✅ Relatively simple configuration

Suitable for:
- Development/testing environments
- Production with additional hardening
- Cross-cloud communication
- Remote container access
- IoT device communication

---

**Document Version**: 1.0  
**Last Updated**: December 2025  
**Purpose**: Task 3 - Docker Networking Exercise
