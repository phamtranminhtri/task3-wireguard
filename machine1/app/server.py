#!/usr/bin/env python3
"""
Backend API Server for Machine 1
Demonstrates inter-container communication over WireGuard VPN
"""

from flask import Flask, jsonify, request, send_file
from flask_cors import CORS
import os
import time
import socket
from datetime import datetime
import logging

app = Flask(__name__)
CORS(app)

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Configuration
PORT = int(os.getenv('PORT', 5000))
MACHINE_NAME = os.getenv('MACHINE_NAME', 'Machine1')

# Store connection statistics
stats = {
    'requests_total': 0,
    'requests_success': 0,
    'requests_failed': 0,
    'start_time': datetime.now().isoformat(),
    'last_request_time': None
}


@app.route('/')
def index():
    """Root endpoint"""
    return jsonify({
        'service': 'WireGuard VPN Demo - Backend API',
        'machine': MACHINE_NAME,
        'hostname': socket.gethostname(),
        'status': 'running',
        'endpoints': {
            '/': 'This information',
            '/health': 'Health check',
            '/info': 'System information',
            '/echo': 'Echo service (POST)',
            '/ping': 'Simple ping test',
            '/stats': 'Connection statistics',
            '/data': 'Sample data endpoint',
            '/testfile': 'Download test file'
        }
    })


@app.route('/health')
def health():
    """Health check endpoint"""
    return jsonify({
        'status': 'healthy',
        'machine': MACHINE_NAME,
        'timestamp': datetime.now().isoformat()
    })


@app.route('/info')
def info():
    """System information endpoint"""
    try:
        hostname = socket.gethostname()
        local_ip = socket.gethostbyname(hostname)
        
        # Try to get WireGuard IP
        import subprocess
        try:
            wg_ip = subprocess.check_output(
                "ip addr show wg0 2>/dev/null | grep 'inet ' | awk '{print $2}' | cut -d/ -f1",
                shell=True
            ).decode().strip()
        except:
            wg_ip = "N/A"
        
        return jsonify({
            'machine': MACHINE_NAME,
            'hostname': hostname,
            'local_ip': local_ip,
            'wireguard_ip': wg_ip,
            'port': PORT,
            'uptime': str(datetime.now() - datetime.fromisoformat(stats['start_time'])),
            'timestamp': datetime.now().isoformat()
        })
    except Exception as e:
        logger.error(f"Error getting system info: {e}")
        return jsonify({'error': str(e)}), 500


@app.route('/ping')
def ping():
    """Simple ping endpoint for connectivity testing"""
    stats['requests_total'] += 1
    stats['requests_success'] += 1
    stats['last_request_time'] = datetime.now().isoformat()
    
    return jsonify({
        'message': 'pong',
        'machine': MACHINE_NAME,
        'timestamp': datetime.now().isoformat(),
        'request_number': stats['requests_total']
    })


@app.route('/echo', methods=['POST'])
def echo():
    """Echo service - returns the posted data"""
    stats['requests_total'] += 1
    
    try:
        data = request.get_json()
        stats['requests_success'] += 1
        stats['last_request_time'] = datetime.now().isoformat()
        
        return jsonify({
            'received': data,
            'machine': MACHINE_NAME,
            'timestamp': datetime.now().isoformat(),
            'size_bytes': len(str(data))
        })
    except Exception as e:
        stats['requests_failed'] += 1
        logger.error(f"Echo error: {e}")
        return jsonify({'error': str(e)}), 400


@app.route('/stats')
def get_stats():
    """Return connection statistics"""
    uptime = datetime.now() - datetime.fromisoformat(stats['start_time'])
    
    return jsonify({
        'machine': MACHINE_NAME,
        'statistics': {
            **stats,
            'uptime_seconds': uptime.total_seconds(),
            'requests_per_minute': stats['requests_total'] / (uptime.total_seconds() / 60) if uptime.total_seconds() > 0 else 0
        },
        'timestamp': datetime.now().isoformat()
    })


@app.route('/data')
def get_data():
    """Sample data endpoint with configurable size"""
    size_kb = request.args.get('size', default=10, type=int)
    
    stats['requests_total'] += 1
    stats['requests_success'] += 1
    stats['last_request_time'] = datetime.now().isoformat()
    
    # Generate sample data
    data = {
        'machine': MACHINE_NAME,
        'timestamp': datetime.now().isoformat(),
        'size_kb': size_kb,
        'payload': 'x' * (size_kb * 1024)  # Generate data of specified size
    }
    
    return jsonify(data)


@app.route('/testfile')
def get_testfile():
    """Generate and return a test file for throughput testing"""
    size_mb = request.args.get('size', default=10, type=int)
    
    stats['requests_total'] += 1
    stats['requests_success'] += 1
    
    # Generate test file
    test_file = '/tmp/testfile'
    os.system(f'dd if=/dev/zero of={test_file} bs=1M count={size_mb} 2>/dev/null')
    
    return send_file(test_file, as_attachment=True, download_name=f'testfile_{size_mb}MB.bin')


@app.route('/latency-test')
def latency_test():
    """Endpoint for latency testing - returns immediately with timestamp"""
    request_time = datetime.now()
    
    stats['requests_total'] += 1
    stats['requests_success'] += 1
    stats['last_request_time'] = request_time.isoformat()
    
    return jsonify({
        'machine': MACHINE_NAME,
        'request_received': request_time.isoformat(),
        'server_timestamp_ms': int(request_time.timestamp() * 1000)
    })


@app.before_request
def before_request():
    """Log each request"""
    logger.info(f"Request: {request.method} {request.path} from {request.remote_addr}")


@app.after_request
def after_request(response):
    """Add headers to response"""
    response.headers['X-Machine'] = MACHINE_NAME
    response.headers['X-Timestamp'] = datetime.now().isoformat()
    return response


if __name__ == '__main__':
    logger.info(f"Starting {MACHINE_NAME} Backend API Server on port {PORT}")
    logger.info(f"Hostname: {socket.gethostname()}")
    
    app.run(
        host='0.0.0.0',
        port=PORT,
        debug=False,
        threaded=True
    )
