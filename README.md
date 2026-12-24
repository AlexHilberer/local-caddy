# local-caddy

Reverse proxy for a single-host homelab, based on [Caddy](https://caddyserver.com/). It terminates HTTPS for every service under one domain with a single wildcard certificate from Let's Encrypt, and protects selected services with forward authentication against the SSO provider (`local-authentik`).

## How it works

- **One site, one certificate.** The `Caddyfile` has a single wildcard site (`*.hilberer.dev`). A `handle` block per service matches the host name and proxies to the service's port on the host. Unknown names are dropped.
- **No public exposure needed.** Certificates are issued with the ACME DNS-01 challenge, so no inbound port has to be reachable from the internet. The names resolve to the host only on the local network (see `local-coredns`).
- **DNS-01 without a DNS API.** The domain's DNS provider has no API, so `_acme-challenge.<domain>` is a CNAME to a DuckDNS name. Caddy writes the challenge TXT record there (`dns_challenge_override_domain`) through the [`caddy-dns/duckdns`](https://github.com/caddy-dns/duckdns) module, which the `Dockerfile` compiles in with `xcaddy`. The certificate renews itself.
- **Forward authentication.** For services without their own sign-in, a `forward_auth` directive asks the authentik embedded outpost whether the request is authenticated and copies the identity headers to the upstream. The outpost path (`/outpost.goauthentik.io/*`) is proxied to authentik as well.
- Services that sign in with OIDC themselves are proxied plainly.

## Layout

| Path | Purpose |
|------|---------|
| `Caddyfile` | Wildcard site, TLS block (DNS-01) and one `handle` per service |
| `Dockerfile` | Builds Caddy with the DuckDNS module (a few minutes on a Raspberry Pi) |
| `docker-compose.yml` | The `caddy` service on host ports 80 and 443 and metrics on `172.17.0.1:9180`; certificates live in the volume `data` |
| `.env.example` | `DUCKDNS_TOKEN`, `DUCKDNS_DOMAIN`, optional `ACME_CA`; copy to `.env` (git-ignored) |
| `.github/workflows/deploy.yml` | Builds and deploys on push to `main` via a self-hosted runner, then reloads the config |

## Configuration

| Variable | Meaning |
|----------|---------|
| `DUCKDNS_TOKEN` | Token for writing the challenge record |
| `DUCKDNS_DOMAIN` | DuckDNS name that `_acme-challenge.<domain>` points to |
| `ACME_CA` | ACME directory; defaults to Let's Encrypt production, use the staging URL for first tests |

## Run

```bash
cp .env.example .env     # fill in the values
docker compose up -d --build
```

Add a service by adding a `handle` block to the `Caddyfile`, then validate and reload:

```bash
docker compose run --rm caddy caddy validate --config /etc/caddy/Caddyfile
docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile
```

## Operations

- The `Caddyfile` is bind-mounted as a single file. An editor or `sed -i` that replaces the file leaves the container with the old inode; recreate the container with `docker compose up -d --force-recreate` in that case.
- Prometheus metrics (requests, status codes, latency per host) are served on `172.17.0.1:9180/metrics`, reachable from containers but not from the network.
- The proxy reaches services through `host.docker.internal` (mapped to the host gateway), so services only need a published port on the host.
- Certificates and ACME state are in the volume `data`; keep it across rebuilds to avoid rate limits.
