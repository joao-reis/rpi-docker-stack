# Raspberry Pi Docker Stack

A small, modular Docker Compose stack for common Raspberry Pi homelab services. The repository is intended to be reproducible and safe to manage remotely: Compose is the source of truth, and the installer only starts services selected by the operator.

## Included services

| Service | Purpose | Default endpoint |
|---|---|---|
| Pi-hole | DNS filtering and DHCP (host networking) | `http://<pi-ip>/admin` |
| Unbound | Recursive DNS resolver used by Pi-hole | `127.0.0.1:5335` on the host |
| Cloudflared | Cloudflare Tunnel connector | Outbound connection |
| Nginx | Static web server | `http://<pi-ip>:8080` |
| Glances | Host/container monitoring | `http://<pi-ip>:61208` |

OpenClaw and Tailscale are not provisioned by this baseline yet. Their current deployment, persistent data paths, authentication method, and network boundaries must be mapped before migrating them into this repository. In particular, Tailscale must remain independently restartable and must not share OpenClaw's network namespace.

## Requirements

- Raspberry Pi OS / Debian-based Linux on ARM64 (or another Docker-supported Linux host).
- Docker Engine and the Docker Compose v2 plugin (`docker compose`).
- Git.
- Ports 53 and 80 available on the host if you select Pi-hole. Pi-hole uses host networking.

## Guided installation

```bash
git clone https://github.com/joao-reis/rpi-docker-stack.git
cd rpi-docker-stack
cp .env.example .env
nano .env
chmod +x scripts/install.sh
./scripts/install.sh
```

The installer offers the available services and starts only the selected ones. Selecting Pi-hole also starts Unbound through `depends_on`. The installer does not install Docker, change host networking, configure the router, or modify services outside this Compose project.

Before selecting Pi-hole, set a unique `WEBPASSWORD` in `.env`. Before selecting Cloudflared, set `TUNNEL_TOKEN` from the Cloudflare Zero Trust dashboard. Never commit `.env` or paste tokens into issues/PRs.

## Manual management

Run all commands from the repository root. You can start, stop, update, and inspect each service independently:

```bash
# Start individual services (Pi-hole automatically starts Unbound)
docker compose up -d nginx
docker compose up -d pihole
docker compose up -d cloudflared
docker compose up -d glances

# Inspect status and logs
docker compose ps
docker compose logs -f pihole
docker compose logs -f unbound

# Stop one service
docker compose stop nginx

# Restart one service
docker compose restart cloudflared

# Pull updated images, then recreate selected services
docker compose pull nginx
docker compose up -d nginx
```

To stop the whole stack:

```bash
docker compose down
```

`docker compose down` removes containers and the project network; bind-mounted service data remains on disk.

## Repository layout

```text
.
├── docker-compose.yml       # Single source of truth for all Compose services
├── .env.example             # Safe template; copy to the ignored .env file
├── scripts/
│   └── install.sh           # Guided service selection
├── pihole/
│   ├── unbound/             # Unbound configuration
│   └── data/                # Runtime data (ignored by Git)
└── webserver/
    ├── conf/                # Nginx virtual-host configuration
    └── www/                 # Static website files
```

## Operational notes

- Pi-hole runs with `network_mode: host` because it provides DNS/DHCP on the host network. Check for existing DNS/DHCP services and port conflicts before enabling it.
- Unbound is a dependency of Pi-hole and listens on host port `5335`.
- Cloudflared uses the token from the root `.env`; Compose interpolation and container environment are both configured from that same file.
- Persistent data is stored in bind mounts under this repository. Back up `pihole/data`, `.env`, and any custom Nginx configuration separately and securely.
- Image tags are intentionally visible in `docker-compose.yml`; review upstream release notes before changing versions.
- Do not expose Docker's API socket over TCP. Glances receives the socket read-only, but Docker socket access still provides sensitive host visibility.

## Troubleshooting

```bash
# Validate the Compose model without starting containers
docker compose config --quiet

# Pi-hole / DNS status
docker compose ps
docker compose logs --tail=100 pihole unbound

dig @127.0.0.1 -p 5335 cloudflare.com

# Cloudflare Tunnel
docker compose logs --tail=100 cloudflared
```

## License

MIT
