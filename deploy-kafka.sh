#!/bin/bash

# Kafka Cluster Deployment Script
# Target VM: 172.16.20.250

set -e

VM_IP="172.16.20.250"
VM_USER="root"
VM_PASS="ubuntu"
REMOTE_DIR="/opt/kafka-cluster"

echo "=========================================="
echo "Kafka KRaft Cluster Deployment Script"
echo "=========================================="
echo "Target VM: ${VM_IP}"
echo "Remote Directory: ${REMOTE_DIR}"
echo ""

# Function to execute commands on remote VM
remote_exec() {
    sshpass -p "${VM_PASS}" ssh -o StrictHostKeyChecking=no "${VM_USER}@${VM_IP}" "$1"
}

# Function to copy files to remote VM
remote_copy() {
    sshpass -p "${VM_PASS}" scp -o StrictHostKeyChecking=no "$1" "${VM_USER}@${VM_IP}:$2"
}

echo "Step 1: Checking SSH connectivity..."
if sshpass -p "${VM_PASS}" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 "${VM_USER}@${VM_IP}" "echo 'Connection successful'"; then
    echo "✓ SSH connection successful"
else
    echo "✗ Failed to connect to VM"
    exit 1
fi

echo ""
echo "Step 2: Waiting for package manager to be available..."
remote_exec "
    # Wait for dpkg lock to be released
    while sudo fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 ; do
        echo 'Waiting for other package managers to finish...'
        sleep 5
    done
    echo 'Package manager is now available'
"

echo ""
echo "Step 3: Installing prerequisites on VM..."
remote_exec "apt-get update && apt-get install -y ca-certificates curl gnupg lsb-release sshpass"

echo ""
echo "Step 4: Installing Docker..."
remote_exec "
    if ! command -v docker &> /dev/null; then
        echo 'Installing Docker...'
        curl -fsSL https://get.docker.com -o get-docker.sh
        sh get-docker.sh
        systemctl enable docker
        systemctl start docker
        rm get-docker.sh
    else
        echo 'Docker already installed'
    fi
"

echo ""
echo "Step 5: Installing Docker Compose..."
remote_exec "
    if ! command -v docker-compose &> /dev/null; then
        echo 'Installing Docker Compose...'
        curl -L \"https://github.com/docker/compose/releases/latest/download/docker-compose-\$(uname -s)-\$(uname -m)\" -o /usr/local/bin/docker-compose
        chmod +x /usr/local/bin/docker-compose
    else
        echo 'Docker Compose already installed'
    fi
"

echo ""
echo "Step 6: Creating remote directory..."
remote_exec "mkdir -p ${REMOTE_DIR}"

echo ""
echo "Step 7: Copying docker-compose.yml to VM..."
remote_copy "docker-compose.yml" "${REMOTE_DIR}/docker-compose.yml"

echo ""
echo "Step 8: Stopping existing containers (if any)..."
remote_exec "cd ${REMOTE_DIR} && docker-compose down -v || true"

echo ""
echo "Step 9: Starting Kafka cluster..."
remote_exec "cd ${REMOTE_DIR} && docker-compose up -d"

echo ""
echo "Step 10: Waiting for services to start..."
sleep 15

echo ""
echo "Step 11: Checking cluster status..."
remote_exec "cd ${REMOTE_DIR} && docker-compose ps"

echo ""
echo "=========================================="
echo "Deployment Complete!"
echo "=========================================="
echo ""
echo "Kafka Brokers:"
echo "  - Broker 1: ${VM_IP}:19092"
echo "  - Broker 2: ${VM_IP}:19093"
echo "  - Broker 3: ${VM_IP}:19094"
echo ""
echo "Kafka Connect:"
echo "  - REST API: http://${VM_IP}:8083"
echo ""
echo "Kafka UI:"
echo "  - Web Interface: http://${VM_IP}:8080"
echo ""
echo "Useful commands:"
echo "  - View logs: ssh ${VM_USER}@${VM_IP} 'cd ${REMOTE_DIR} && docker-compose logs -f'"
echo "  - Stop cluster: ssh ${VM_USER}@${VM_IP} 'cd ${REMOTE_DIR} && docker-compose stop'"
echo "  - Start cluster: ssh ${VM_USER}@${VM_IP} 'cd ${REMOTE_DIR} && docker-compose start'"
echo "  - Restart cluster: ssh ${VM_USER}@${VM_IP} 'cd ${REMOTE_DIR} && docker-compose restart'"
echo ""
