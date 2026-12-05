#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

SERVICES=(unbound pihole cloudflared nginx glances)

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: Docker is not installed or is not in PATH." >&2
  exit 1
fi
if ! docker compose version >/dev/null 2>&1; then
  echo "Error: Docker Compose v2 plugin is required (docker compose)." >&2
  exit 1
fi

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env from .env.example. Review it before starting services."
fi

printf '\nAvailable services:\n'
printf '  - unbound     Recursive DNS resolver (normally started as a Pi-hole dependency)\n'
printf '  - pihole      DNS filtering and DHCP (host networking)\n'
printf '  - cloudflared Cloudflare Tunnel\n'
printf '  - nginx       Static web server\n'
printf '  - glances     Host monitoring\n\n'
read -r -p "Services to start (comma-separated, or 'all') [all]: " selection
selection="${selection//[[:space:]]/}"

if [[ -z "$selection" || "$selection" == "all" ]]; then
  selected=(unbound pihole cloudflared nginx glances)
else
  IFS=',' read -r -a selected <<< "$selection"
fi

declare -A seen=()
for service in "${selected[@]}"; do
  valid=false
  for allowed in "${SERVICES[@]}"; do
    [[ "$service" == "$allowed" ]] && valid=true && break
  done
  if [[ "$valid" != true ]]; then
    echo "Unknown service: $service" >&2
    echo "Valid services: ${SERVICES[*]}" >&2
    exit 2
  fi
done

unique=()
for service in "${selected[@]}"; do
  if [[ -z "${seen[$service]+x}" ]]; then
    unique+=("$service")
    seen[$service]=1
  fi
done
selected=("${unique[@]}")

if [[ " ${selected[*]} " == *" cloudflared "* ]]; then
  token="$(grep -E '^TUNNEL_TOKEN=' .env | tail -n1 | cut -d= -f2- || true)"
  if [[ -z "$token" || "$token" == "replace_with_your_cloudflare_tunnel_token" ]]; then
    echo "Set TUNNEL_TOKEN in .env before selecting cloudflared." >&2
    exit 3
  fi
fi

if [[ " ${selected[*]} " == *" pihole "* ]]; then
  password="$(grep -E '^WEBPASSWORD=' .env | tail -n1 | cut -d= -f2- || true)"
  if [[ -z "$password" || "$password" == "change_me" ]]; then
    echo "Set WEBPASSWORD in .env before selecting pihole." >&2
    exit 3
  fi
  mkdir -p pihole/data/etc-pihole pihole/data/etc-dnsmasq.d
fi

mkdir -p webserver/www webserver/conf

printf '\nStarting: %s\n' "${selected[*]}"
docker compose up -d "${selected[@]}"

printf '\nDone. Check status with: docker compose ps\n'
