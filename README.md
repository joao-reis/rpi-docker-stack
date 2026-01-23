# Raspberry Pi Docker Stack

A complete Docker setup for running Pi-hole with Unbound (recursive DNS), Nginx, and Cloudflare Tunnel as separate services on a Raspberry Pi.

## Architecture

```
                                 Internet
                                    │
                                    ▼
                     ┌──────────────────────────┐
                     │    Cloudflare Network    │
                     │  (SSL/TLS termination)   │
                     └──────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│  Raspberry Pi                                                       │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  cloudflared/ (host network mode)                             │  │
│  │  Routes external traffic to local services                    │  │
│  │                                                               │  │
│  │    web.domain.com  ───► localhost:8080 (nginx)                │  │
│  │    app.domain.com  ───► localhost:xxxx (other services)       │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌────────────────────────┐    ┌────────────────────────────────┐   │
│  │  webserver/            │    │  pihole/ (host network)        │   │
│  │                        │    │                                │   │
│  │  ┌──────────────────┐  │    │  ┌────────────────────────┐    │   │
│  │  │      nginx       │  │    │  │       pihole           │    │   │
│  │  │    Port: 8080    │  │    │  │  DNS:  53 (UDP/TCP)    │    │   │
│  │  └──────────────────┘  │    │  │  DHCP: 67 (UDP)        │    │   │
│  │                        │    │  │  Web:  80/443          │    │   │
│  └────────────────────────┘    │  └───────────┬────────────┘    │   │
│                                │              │                 │   │
│                                │              ▼                 │   │
│                                │  ┌────────────────────────┐    │   │
│                                │  │       unbound          │    │   │
│                                │  │  Recursive DNS: 5335   │    │   │
│                                │  │  (no third-party DNS)  │    │   │
│                                │  └────────────────────────┘    │   │
│                                └────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
                         ┌───────────────────┐
                         │    LAN Devices    │
                         │   (DNS & DHCP)    │
                         └───────────────────┘
```

### Directory Structure

```
rpi-docker-stack/
├── cloudflared/          # Cloudflare Tunnel (exposes services to internet)
│   ├── docker-compose.yml
│   └── .env
├── pihole/               # Pi-hole + Unbound (DNS & DHCP)
│   ├── docker-compose.yml
│   ├── .env
│   └── unbound/
└── webserver/            # Nginx (static web hosting)
    ├── docker-compose.yml
    ├── conf/
    └── www/
```

## Features

- **Pi-hole**: Network-wide ad blocking with DNS and DHCP server
- **Unbound**: Recursive DNS resolver (no third-party DNS providers)
- **Nginx**: Web server for hosting static sites
- **Cloudflare Tunnel**: Standalone tunnel service that can expose any local service to the internet (without port forwarding)

## Prerequisites

- Raspberry Pi (tested on Pi 4/5 with Raspberry Pi OS)
- Docker and Docker Compose installed
- (Optional) Cloudflare account for tunnel

## Quick Start

### 1. Clone the repository

```bash
git clone https://github.com/joao-reis/rpi-docker-stack.git
cd rpi-docker-stack
```

### 2. Configure Pi-hole

```bash
cd pihole
cp .env.example .env
# Edit .env with your settings
vim .env
```

### 3. Start Pi-hole stack

```bash
cd pihole
docker compose up -d
```

### 4. Configure Cloudflare Tunnel (Optional)

```bash
cd cloudflared
cp .env.example .env
# Add your Cloudflare tunnel token
vim .env
```

### 5. Start Cloudflare Tunnel

```bash
cd cloudflared
docker compose up -d
```

### 6. Configure Webserver (Optional)

```bash
cd webserver
# No .env needed - just static files
```

### 7. Start Webserver stack

```bash
cd webserver
docker compose up -d
```

## Configuration

### Pi-hole

Edit `pihole/.env` to customize:

| Variable | Description | Default |
|----------|-------------|---------|
| `TZ` | Timezone | `Europe/Lisbon` |
| `WEBPASSWORD` | Pi-hole admin password | `changeme` |
| `DHCP_START` | DHCP range start | `192.168.1.201` |
| `DHCP_END` | DHCP range end | `192.168.1.251` |
| `DHCP_ROUTER` | Gateway IP | `192.168.1.1` |
| `INTERFACE` | Network interface | `eth0` |

### Cloudflare Tunnel

Edit `cloudflared/.env`:

| Variable | Description |
|----------|-------------|
| `TUNNEL_TOKEN` | Cloudflare tunnel token (from Zero Trust dashboard) |

### Webserver

No configuration needed. Just add static files to `webserver/www/`.

## Access

| Service | URL | Network |
|---------|-----|---------|
| Pi-hole Admin | `https://<pi-ip>/admin` | LAN only |
| Nginx | `http://<pi-ip>:8080` | LAN |
| Nginx (via tunnel) | `https://your-domain.com` | Internet |

## Commands

### Pi-hole

```bash
# Start
cd pihole && docker compose up -d

# Stop
cd pihole && docker compose down

# View logs
docker logs -f pihole

# Update blocklists
docker exec pihole pihole -g

# Change password
docker exec pihole pihole setpassword 'newpassword'
```

### Cloudflare Tunnel

```bash
# Start
cd cloudflared && docker compose up -d

# Stop
cd cloudflared && docker compose down

# View logs
docker logs -f cloudflared
```

### Webserver

```bash
# Start
cd webserver && docker compose up -d

# Stop
cd webserver && docker compose down

# View logs
docker logs -f nginx
```

## Updating

```bash
# Pull latest images
docker compose pull

# Restart with new images
docker compose up -d
```

## Security Notes

1. **Cloudflare tunnel only exposes what you configure** - Services must be explicitly added in Zero Trust dashboard
2. **Pi-hole uses host network** - Required for DHCP to work properly
3. **Change default password** - Always change the default Pi-hole password

## Ports Summary

| Port | Service | Exposed to |
|------|---------|------------|
| 53 | Pi-hole DNS | LAN only |
| 67 | Pi-hole DHCP | LAN only |
| 80/443 | Pi-hole Web UI | LAN only |
| 5335 | Unbound | localhost only |
| 8080 | Nginx | LAN + Internet (via tunnel) |

## Troubleshooting

### DNS not working
```bash
# Check if unbound is responding
dig @127.0.0.1 -p 5335 google.com

# Check Pi-hole status
docker exec pihole pihole status
```

### DHCP not working
- Ensure Pi-hole container uses `network_mode: host`
- Disable DHCP on your router
- Check `INTERFACE` matches your Pi's network interface

### Cloudflare tunnel not connecting
```bash
# Check cloudflared logs
docker logs cloudflared

# Verify tunnel token is correct in cloudflared/.env
```

## License

MIT License - feel free to use and modify as needed.

## Credits

- [Pi-hole](https://pi-hole.net/)
- [Unbound](https://nlnetlabs.nl/projects/unbound/)
- [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-apps/)
