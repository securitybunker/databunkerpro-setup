#!/bin/bash
# Get a Let's Encrypt certificate for Databunker Pro and renew it automatically.
# Run from a docker-compose-* directory: sudo ../scripts/gen-cert.sh vault.your-company.com

set -euo pipefail

# Copy the certificate to DIR/certs, readable by the container user (1000), and restart Databunker Pro
install_cert() {
  local live=$1 dir=$2
  mkdir -p "$dir/certs"
  install -o 1000 -g 1000 -m 444 "$live/fullchain.pem" "$dir/certs/server.cer"
  install -o 1000 -g 1000 -m 400 "$live/privkey.pem" "$dir/certs/server.key"
  cd "$dir"
  if [ -n "$(docker compose ps -q databunkerpro)" ]; then
    docker compose restart databunkerpro
  fi
}

# certbot runs the script this way after each renewal
if [ "${1:-}" = "--install" ]; then
  install_cert "$RENEWED_LINEAGE" "$2"
  exit
fi

if [ $# -ne 1 ]; then
  echo "Usage: sudo $0 <domain>" >&2
  exit 1
fi
if [ ! -f docker-compose.yml ]; then
  echo "Run this script from a docker-compose-* directory." >&2
  exit 1
fi
if [ "$(id -u)" -ne 0 ]; then
  echo "Run this script with sudo." >&2
  exit 1
fi

DOMAIN=$1
SCRIPT=$(realpath "$0")

command -v certbot >/dev/null || apt-get install -y certbot

certbot certonly --standalone --keep-until-expiring --cert-name "$DOMAIN" -d "$DOMAIN" \
  --deploy-hook "$(printf '%q --install %q' "$SCRIPT" "$PWD")"

install_cert "/etc/letsencrypt/live/$DOMAIN" "$PWD"
echo "Certificate installed. Databunker Pro will use https://$DOMAIN:3000"
