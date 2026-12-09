# local-caddy

Homelab setup of [Caddy](https://caddyserver.com/): the reverse proxy for `*.hilberer.dev`, with one wildcard certificate from Let's Encrypt. This repository only holds the configuration; the image is the upstream `caddy` image built with the [DuckDNS DNS plugin](https://github.com/caddy-dns/duckdns).

## Files

| File | Purpose |
|------|---------|
| `Dockerfile` | Builds Caddy with `caddy-dns/duckdns` (xcaddy; takes a few minutes on the Pi) |
| `Caddyfile` | One site `*.hilberer.dev` with a TLS block (DNS-01) and one `handle` per service |
| `docker-compose.yml` | The `caddy` service on host ports 80 and 443; certificates live in the volume `data` |
| `.env.example` | `DUCKDNS_TOKEN`, `DUCKDNS_DOMAIN`, optional `ACME_CA`; copy to `.env` (git-ignored) |

## How the certificate works

- DNS-01 proves control of the zone with a TXT record at `_acme-challenge.hilberer.dev`. The zone itself is at Strato, which has no API, so that name is a CNAME to a DuckDNS name (`DUCKDNS_DOMAIN`). Caddy writes the TXT record there with the DuckDNS token (`dns_challenge_override_domain`).
- The certificate covers `*.hilberer.dev` and renews itself.

## Run

```bash
cp .env.example .env     # fill in the values
docker compose up -d --build
```

Services are reached by name on port 443, for example `https://cronn.hilberer.dev`. CoreDNS (`local-coredns`) resolves the names to the Pi; the proxy forwards them to the service ports on the host.

## Notes

- Every service is one `handle` block in the `Caddyfile`; unknown names are dropped.
- Use `ACME_CA` with the staging URL until the first certificate works.
- Check the file: `docker compose run --rm caddy caddy validate --config /etc/caddy/Caddyfile`.
