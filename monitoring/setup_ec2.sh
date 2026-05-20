#!/usr/bin/env bash
# Bootstrap the monitoring stack on an Ubuntu EC2 instance.
# Run this once after SSH-ing into the EC2 host as `ubuntu`.
#
#   chmod +x monitoring/setup_ec2.sh
#   ./monitoring/setup_ec2.sh

set -euo pipefail

PUBLIC_IP="$(curl -fsS http://169.254.169.254/latest/meta-data/public-ipv4 \
               2>/dev/null || echo 'unknown')"

echo "==> Public IP detected: ${PUBLIC_IP}"

if ! command -v docker >/dev/null 2>&1; then
  echo "==> Installing Docker"
  curl -fsSL https://get.docker.com | sudo sh
  sudo usermod -aG docker "$USER"
  echo "==> Docker installed. Re-login or run: newgrp docker"
fi

if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker daemon not reachable. Run 'newgrp docker' and retry."
  exit 1
fi

cd "$(dirname "$0")"
echo "==> Bringing the monitoring stack up"
docker compose up -d

sleep 5
docker compose ps

cat <<EOF

================================================================
  Monitoring stack is up. Access via the EC2 public IP:

    Grafana     : http://${PUBLIC_IP}:3000   (admin / admin)
    Prometheus  : http://${PUBLIC_IP}:9090
    Pushgateway : http://${PUBLIC_IP}:9091

  Make sure the EC2 Security Group allows TCP 3000, 9090, 9091
  from your admin IP and from the Ansible controller IP.

  Push existing reports now from the Ansible controller:
    ansible-playbook monitoring/push_all_reports.yml \\
      -e pushgateway_url=http://${PUBLIC_IP}:9091
================================================================
EOF
