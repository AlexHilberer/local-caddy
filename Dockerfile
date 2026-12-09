FROM caddy:builder AS build
RUN xcaddy build --with github.com/caddy-dns/duckdns

FROM caddy:latest
COPY --from=build /usr/bin/caddy /usr/bin/caddy
