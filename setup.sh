#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

echo "🚀 Starting iptables lab environment..."
docker compose up -d

echo "⏳ Waiting for containers to initialize..."
sleep 3

echo "📦 Installing networking dependencies on Server (10.0.5.10)..."
docker exec iptables_server bash -c "apt-get update && apt-get install -y iptables iproute2 iputils-ping curl netcat-traditional python3"

echo "📦 Installing networking dependencies on Client (10.0.5.20)..."
docker exec iptables_client bash -c "apt-get update && apt-get install -y iptables iproute2 iputils-ping curl netcat-traditional"

echo "✅ Setup complete! The lab is ready."
echo ""
echo "To enter the Server: docker exec -it iptables_server bash"
echo "To enter the Client: docker exec -it iptables_client bash"
