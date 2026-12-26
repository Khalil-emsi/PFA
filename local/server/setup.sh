#!/usr/bin/env bash
# Usage: setup.sh [folder containing compose.yaml and .env]   (as root, on either site's app server)
# Installs Docker and the speed test tool, starts the app and applies the BEFORE state.
set -euo pipefail
cd "${1:-$(dirname "$0")}"

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq docker.io docker-compose docker-buildx iperf3 >/dev/null

docker compose up -d --build --wait --quiet-pull

# BEFORE state: an employee reuses the app password for SSH, and SSH accepts passwords.
# Sprint 6 removes this file and the password.
set -a; . ./.env; set +a
id "$APP_USER" >/dev/null 2>&1 || useradd --create-home --shell /bin/bash "$APP_USER"
echo "$APP_USER:$APP_PASSWORD" | chpasswd
# sshd keeps the first value it reads, so this must sort before cloud-init's 50-*.conf
echo 'PasswordAuthentication yes' > /etc/ssh/sshd_config.d/10-before.conf
sshd -t
systemctl reload ssh
