# WireGuard VPN Setup Guide

## Complete Step-by-Step Instructions

This guide will walk you through setting up a WireGuard VPN tunnel between two WSL instances to enable secure container communication.

---

## Prerequisites

### On Both Machines

1. **WSL2** running Ubuntu or Debian
2. **Docker** installed
3. **Docker Compose** installed
4. **Root/sudo access**
5. **Network connectivity** between machines

### Check Prerequisites

```bash
# Check WSL version
wsl --version

# Check Docker
docker --version
docker-compose --version  # or: docker compose version

# Check you're in WSL
uname -a
```

---

## Part 1: Initial Setup (On Both Machines)

### Step 1: Clone or Copy the Project

```bash
cd /home/minht/projects/docker-2
# The task3-wireguard directory should be present
cd task3-wireguard
```

### Step 2: Make Scripts Executable

```bash
chmod +x scripts/*.sh
chmod +x machine1/setup.sh
chmod +x machine2/setup.sh
```

---

## Part 2: Generate WireGuard Keys

### On Either Machine (Only Once)

```bash
cd scripts
./generate-keys.sh
```

This will generate:
- `keys/machine1_private.key`
- `keys/machine1_public.key`
- `keys/machine2_private.key`
- `keys/machine2_public.key`
- `keys/key-mapping.txt` (summary)

**IMPORTANT**: Save these keys! You'll need to copy them to both machines.

---

## Part 3: Configure Machine 1 (Server)

### Step 1: Get Machine 1's IP Address

On Machine 1 (Windows host running WSL1):

```bash
# Get WSL IP address
ip addr show eth0 | grep 'inet ' | awk '{print $2}' | cut -d/ -f1

# Example output: 172.20.10.5
```

**Save this IP address** - Machine 2 will need it!

### Step 2: Edit WireGuard Configuration

On Machine 1:

```bash
cd /home/minht/projects/docker-2/task3-wireguard/machine1
nano wireguard/wg0.conf
```

Replace the placeholders:

```ini
[Interface]
PrivateKey = <PASTE_MACHINE1_PRIVATE_KEY_HERE>
Address = 10.8.0.1/24
ListenPort = 51820
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -A FORWARD -o wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

[Peer]
PublicKey = <PASTE_MACHINE2_PUBLIC_KEY_HERE>
AllowedIPs = 10.8.0.2/32, 172.21.0.0/24
PersistentKeepalive = 25
```

### Step 3: Run Setup Script

```bash
cd /home/minht/projects/docker-2/task3-wireguard/machine1
sudo ./setup.sh
```

This will:
- Check prerequisites
- Build Docker images
- Start WireGuard server
- Start backend API application

### Step 4: Verify Machine 1 is Running

```bash
# Check containers
docker-compose ps

# Check WireGuard
docker exec wireguard-server wg show

# Check logs
docker-compose logs -f wireguard-server
```

---

## Part 4: Configure Machine 2 (Client)

### Step 1: Edit WireGuard Configuration

On Machine 2:

```bash
cd /home/minht/projects/docker-2/task3-wireguard/machine2
nano wireguard/wg0.conf
```

Replace the placeholders:

```ini
[Interface]
PrivateKey = <PASTE_MACHINE2_PRIVATE_KEY_HERE>
Address = 10.8.0.2/24
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -A FORWARD -o wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

[Peer]
PublicKey = <PASTE_MACHINE1_PUBLIC_KEY_HERE>
Endpoint = <MACHINE1_IP_ADDRESS>:51820
AllowedIPs = 10.8.0.1/32, 172.20.0.0/24
PersistentKeepalive = 25
```

**CRITICAL**: Replace `<MACHINE1_IP_ADDRESS>` with the IP you got in Part 3, Step 1!

### Step 2: Run Setup Script

```bash
cd /home/minht/projects/docker-2/task3-wireguard/machine2
sudo ./setup.sh
```

### Step 3: Verify Machine 2 is Running

```bash
# Check containers
docker-compose ps

# Check WireGuard connection
docker exec wireguard-client wg show

# Test ping to Machine 1
docker exec wireguard-client ping -c 4 10.8.0.1
```

---

## Part 5: Test Connectivity

### On Either Machine

```bash
cd /home/minht/projects/docker-2/task3-wireguard/scripts
./test-connectivity.sh
```

Expected output:
```
✓ VPN CONNECTION SUCCESSFUL
```

### Manual Tests

**From Machine 1:**
```bash
docker exec wireguard-server ping -c 4 10.8.0.2
```

**From Machine 2:**
```bash
docker exec wireguard-client ping -c 4 10.8.0.1
```

---

## Part 6: Test Applications

### Test Backend API (from Machine 2)

```bash
# From Machine 2
docker exec wireguard-client wget -qO- http://10.8.0.1:5000/
docker exec wireguard-client wget -qO- http://10.8.0.1:5000/health
docker exec wireguard-client wget -qO- http://10.8.0.1:5000/ping
```

### Check Application Logs

**Machine 1:**
```bash
docker-compose logs -f backend-api
```

**Machine 2:**
```bash
docker-compose logs -f database-service
```

---

## Part 7: Run Performance Tests

### Latency Test

```bash
cd /home/minht/projects/docker-2/task3-wireguard/scripts
./measure-latency.sh
```

### Throughput Test

**On Machine 2 (start server):**
```bash
docker exec wireguard-client iperf3 -s
```

**On Machine 1 (run test):**
```bash
cd /home/minht/projects/docker-2/task3-wireguard/scripts
./measure-throughput.sh
```

### Continuous Monitoring

```bash
cd /home/minht/projects/docker-2/task3-wireguard/scripts
./monitor-metrics.sh 300  # Monitor for 300 seconds (5 minutes)
```

---

## Part 8: View Results

All test results are saved to: `task3-wireguard/results/`

```bash
cd /home/minht/projects/docker-2/task3-wireguard/results
ls -lh

# View latest results
cat $(ls -t monitoring_*.txt | head -1)
```

---

## Troubleshooting

### VPN Not Connecting

1. **Check firewall on Machine 1:**
   ```bash
   # Allow UDP port 51820
   sudo ufw allow 51820/udp
   ```

2. **Verify keys are correct:**
   ```bash
   # On Machine 1
   docker exec wireguard-server cat /config/wg0.conf
   
   # On Machine 2
   docker exec wireguard-client cat /config/wg0.conf
   ```

3. **Check WireGuard logs:**
   ```bash
   docker logs wireguard-server
   docker logs wireguard-client
   ```

### Can't Reach Backend API

1. **Verify VPN is working:**
   ```bash
   docker exec wireguard-client ping -c 4 10.8.0.1
   ```

2. **Check backend is running:**
   ```bash
   docker ps | grep backend-api
   docker logs backend-api
   ```

3. **Test from within container:**
   ```bash
   docker exec wireguard-client wget -qO- http://10.8.0.1:5000/health
   ```

### High Latency

1. **Check network quality:**
   ```bash
   docker exec wireguard-server ping -c 100 10.8.0.2 | tail -3
   ```

2. **Check MTU settings:**
   ```bash
   docker exec wireguard-server ip link show wg0
   ```

3. **Monitor resource usage:**
   ```bash
   docker stats
   ```

---

## Cleanup

To stop and remove everything:

```bash
cd /home/minht/projects/docker-2/task3-wireguard/scripts
./cleanup.sh
```

---

## Quick Reference

### Important IP Addresses

- **Machine 1 VPN IP**: `10.8.0.1`
- **Machine 2 VPN IP**: `10.8.0.2`
- **Machine 1 Container Network**: `172.20.0.0/24`
- **Machine 2 Container Network**: `172.21.0.0/24`
- **Backend API**: `http://10.8.0.1:5000`

### Useful Commands

```bash
# Check WireGuard status
docker exec wireguard-server wg show
docker exec wireguard-client wg show

# View logs
docker-compose logs -f

# Restart containers
docker-compose restart

# Stop everything
docker-compose down

# Start everything
docker-compose up -d
```

---

## Expected Performance Metrics

Based on WireGuard benchmarks:

| Metric | Expected Value |
|--------|---------------|
| Latency Overhead | 1-3 ms |
| Throughput | 95-98% of baseline |
| Packet Loss | < 0.1% |
| CPU Overhead | 2-5% |
| Memory Overhead | ~50 MB |

---

## Next Steps

After successful setup:

1. ✅ Document your results in the lab report
2. ✅ Take screenshots of successful tests
3. ✅ Compare with other networking methods
4. ✅ Analyze security implications
5. ✅ Set up monitoring/visualization

---

## Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review Docker and WireGuard logs
3. Verify network connectivity between machines
4. Ensure all placeholders in configs are replaced
5. Check that UDP port 51820 is not blocked

---

**Good luck with your implementation!** 🚀
