# caddy-docker-proxy-dynv6

Caddy with [caddy-docker-proxy](https://github.com/lucaslorentz/caddy-docker-proxy) and the
[dynv6 DNS provider](https://github.com/caddy-dns/dynv6) built in. Containers publish their own
routes through labels, and Caddy gets wildcard certificates for a dynv6 zone through the ACME
DNS-01 challenge.

```bash
docker pull ghcr.io/itztas/caddy-docker-proxy-dynv6:latest
```

CI builds the image for amd64 and arm64. Renovate keeps Caddy, the plugins and Alpine up to date,
and every merge to `main` publishes a new `latest`.

## Running it

The container needs the Docker socket, read-only, and the host's docker group so the unprivileged
user (`10001`) can read it. The dynv6 token goes in `DYNV6_TOKEN`.

```yaml
services:
  caddy:
    image: ghcr.io/itztas/caddy-docker-proxy-dynv6:latest
    network_mode: host
    group_add:
      - "985" # the host's docker group
    environment:
      DYNV6_TOKEN: ${DYNV6_TOKEN}
      CADDY_DOCKER_CADDYFILE_PATH: /etc/caddy/Caddyfile
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - caddy-data:/data
    restart: unless-stopped

volumes:
  caddy-data:
```

A `Caddyfile` with the wildcard certificate:

```caddyfile
*.example.dynv6.net {
	tls {
		dns dynv6 {env.DYNV6_TOKEN}
	}
	abort
}
```

Any other container then publishes itself with labels:

```yaml
labels:
  caddy: app.example.dynv6.net
  caddy.reverse_proxy: 127.0.0.1:8080
```
