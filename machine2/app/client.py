#!/usr/bin/env python3
"""
Database/Service Client for Machine 2
Communicates with Machine 1's API server over WireGuard VPN
"""

import time
import socket
import logging
import os
import json
from datetime import datetime
import requests
from threading import Thread

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Configuration
PORT = int(os.getenv('PORT', 6379))
MACHINE_NAME = os.getenv('MACHINE_NAME', 'Machine2')
BACKEND_API_URL = os.getenv('BACKEND_API_URL', 'http://10.8.0.1:5000')

# Connection statistics
stats = {
    'connections_total': 0,
    'connections_success': 0,
    'connections_failed': 0,
    'last_connection_time': None,
    'start_time': datetime.now().isoformat()
}


def test_backend_connectivity():
    """Test connectivity to backend API on Machine 1"""
    logger.info(f"Testing connectivity to backend API at {BACKEND_API_URL}")
    
    try:
        response = requests.get(f"{BACKEND_API_URL}/health", timeout=5)
        if response.status_code == 200:
            logger.info("✓ Successfully connected to backend API")
            data = response.json()
            logger.info(f"Backend response: {data}")
            stats['connections_success'] += 1
            return True
        else:
            logger.error(f"✗ Backend returned status code: {response.status_code}")
            stats['connections_failed'] += 1
            return False
    except requests.exceptions.RequestException as e:
        logger.error(f"✗ Failed to connect to backend API: {e}")
        stats['connections_failed'] += 1
        return False
    finally:
        stats['connections_total'] += 1
        stats['last_connection_time'] = datetime.now().isoformat()


def periodic_health_check():
    """Periodically check backend API health"""
    logger.info("Starting periodic health check (every 30 seconds)")
    
    while True:
        time.sleep(30)
        test_backend_connectivity()


def test_latency():
    """Measure latency to backend API"""
    logger.info("Testing latency to backend API...")
    
    latencies = []
    for i in range(10):
        try:
            start_time = time.time()
            response = requests.get(f"{BACKEND_API_URL}/ping", timeout=5)
            end_time = time.time()
            
            if response.status_code == 200:
                latency_ms = (end_time - start_time) * 1000
                latencies.append(latency_ms)
                logger.info(f"  Ping {i+1}: {latency_ms:.2f} ms")
        except Exception as e:
            logger.error(f"  Ping {i+1} failed: {e}")
        
        time.sleep(1)
    
    if latencies:
        avg_latency = sum(latencies) / len(latencies)
        min_latency = min(latencies)
        max_latency = max(latencies)
        
        logger.info(f"\nLatency Statistics:")
        logger.info(f"  Average: {avg_latency:.2f} ms")
        logger.info(f"  Minimum: {min_latency:.2f} ms")
        logger.info(f"  Maximum: {max_latency:.2f} ms")


def test_data_transfer():
    """Test data transfer capabilities"""
    logger.info("Testing data transfer...")
    
    # Test different payload sizes
    sizes = [1, 10, 50, 100]  # KB
    
    for size in sizes:
        try:
            logger.info(f"  Downloading {size}KB of data...")
            start_time = time.time()
            response = requests.get(f"{BACKEND_API_URL}/data?size={size}", timeout=30)
            end_time = time.time()
            
            if response.status_code == 200:
                duration = end_time - start_time
                throughput = (size * 8) / duration if duration > 0 else 0  # Kbps
                logger.info(f"    Duration: {duration:.3f}s, Throughput: {throughput:.2f} Kbps")
        except Exception as e:
            logger.error(f"    Failed: {e}")


def simple_tcp_server():
    """Simple TCP server for testing"""
    logger.info(f"Starting simple TCP server on port {PORT}")
    
    server_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server_socket.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    
    try:
        server_socket.bind(('0.0.0.0', PORT))
        server_socket.listen(5)
        logger.info(f"✓ TCP server listening on port {PORT}")
        
        while True:
            try:
                client_socket, address = server_socket.accept()
                logger.info(f"Connection received from {address}")
                
                # Send a simple response
                response = json.dumps({
                    'machine': MACHINE_NAME,
                    'timestamp': datetime.now().isoformat(),
                    'message': 'Hello from Machine 2!'
                })
                
                client_socket.send(response.encode())
                client_socket.close()
                
                stats['connections_total'] += 1
                stats['connections_success'] += 1
                
            except Exception as e:
                logger.error(f"Error handling connection: {e}")
                stats['connections_failed'] += 1
    
    except Exception as e:
        logger.error(f"TCP server error: {e}")
    finally:
        server_socket.close()


def print_system_info():
    """Print system information"""
    hostname = socket.gethostname()
    logger.info("="* 60)
    logger.info(f"Machine: {MACHINE_NAME}")
    logger.info(f"Hostname: {hostname}")
    logger.info(f"Port: {PORT}")
    logger.info(f"Backend API: {BACKEND_API_URL}")
    
    # Try to get IP addresses
    try:
        local_ip = socket.gethostbyname(hostname)
        logger.info(f"Local IP: {local_ip}")
    except:
        logger.warning("Could not determine local IP")
    
    try:
        import subprocess
        wg_ip = subprocess.check_output(
            "ip addr show wg0 2>/dev/null | grep 'inet ' | awk '{print $2}' | cut -d/ -f1",
            shell=True
        ).decode().strip()
        if wg_ip:
            logger.info(f"WireGuard IP: {wg_ip}")
    except:
        logger.warning("Could not determine WireGuard IP")
    
    logger.info("="* 60)


def main():
    """Main application"""
    print_system_info()
    
    # Wait a bit for network to initialize
    logger.info("Waiting 5 seconds for network initialization...")
    time.sleep(5)
    
    # Initial connectivity test
    logger.info("\nPerforming initial connectivity test...")
    test_backend_connectivity()
    
    # Run initial tests
    logger.info("\nRunning initial latency test...")
    test_latency()
    
    logger.info("\nRunning initial data transfer test...")
    test_data_transfer()
    
    # Start periodic health check in background
    health_check_thread = Thread(target=periodic_health_check, daemon=True)
    health_check_thread.start()
    
    # Start TCP server (blocks)
    logger.info("\nStarting main service...")
    simple_tcp_server()


if __name__ == '__main__':
    try:
        logger.info(f"Starting {MACHINE_NAME} Database/Service Client")
        main()
    except KeyboardInterrupt:
        logger.info("\nShutting down gracefully...")
    except Exception as e:
        logger.error(f"Fatal error: {e}")
        raise
