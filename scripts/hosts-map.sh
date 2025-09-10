#!/bin/bash
set -e

HOST="dev.local"
IP=$(minikube ip)
ENTRY="$IP $HOST"
BACKUP="/etc/hosts.bak-$(date +%s)"

# Backup /etc/hosts safely
sudo cp /etc/hosts "$BACKUP"

# Remove any existing dev.local entry
grep -v " $HOST" /etc/hosts | sudo tee /etc/hosts.tmp > /dev/null

# Append fresh entry
echo "$ENTRY" | sudo tee -a /etc/hosts.tmp > /dev/null

# Replace original hosts file safely
sudo mv /etc/hosts.tmp /etc/hosts

echo "✅ Mapped $HOST to $IP (backup: $BACKUP)"

