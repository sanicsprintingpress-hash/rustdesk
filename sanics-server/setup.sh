#!/usr/bin/env bash
# Sanics Remote Desk server setup (hbbs + hbbr) for Ubuntu on Oracle Cloud Always Free.
# Run on the VM:  curl -fsSL https://raw.githubusercontent.com/sanicsprintingpress-hash/rustdesk/master/sanics-server/setup.sh | sudo bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run with sudo." >&2
  exit 1
fi

apt-get update -y
apt-get install -y docker.io iptables-persistent
systemctl enable --now docker

# Oracle Ubuntu images block everything except SSH in iptables, even if the cloud security list allows it.
for p in 21114 21115 21116 21117 21118 21119; do
  iptables -C INPUT -p tcp --dport "$p" -j ACCEPT 2>/dev/null || iptables -I INPUT 6 -p tcp --dport "$p" -j ACCEPT
done
iptables -C INPUT -p udp --dport 21116 -j ACCEPT 2>/dev/null || iptables -I INPUT 6 -p udp --dport 21116 -j ACCEPT
netfilter-persistent save

mkdir -p /opt/sanics-server/data

docker rm -f hbbs hbbr 2>/dev/null || true
docker run -d --name hbbs --restart unless-stopped --net=host \
  -v /opt/sanics-server/data:/root rustdesk/rustdesk-server hbbs
docker run -d --name hbbr --restart unless-stopped --net=host \
  -v /opt/sanics-server/data:/root rustdesk/rustdesk-server hbbr

for i in $(seq 1 30); do
  [ -f /opt/sanics-server/data/id_ed25519.pub ] && break
  sleep 1
done

IP=$(curl -fsS https://api.ipify.org || echo "<your VM public IP>")
echo
echo "=============================================="
echo " Sanics server is running."
echo " SANICS_SERVER = $IP"
echo " SANICS_KEY    = $(cat /opt/sanics-server/data/id_ed25519.pub 2>/dev/null || echo 'not ready yet, run: sudo cat /opt/sanics-server/data/id_ed25519.pub')"
echo "=============================================="
echo "Copy those two values and send them to Claude."
