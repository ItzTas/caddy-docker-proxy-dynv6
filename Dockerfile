# caddy-docker-proxy built with the dynv6 DNS provider: Caddy reads its routes from container
# labels and gets wildcard certificates through the ACME DNS-01 challenge.

# The builder runs on the CI host's platform and cross-compiles, so the Go build never goes
# through QEMU. Its tag sets the Caddy version, since xcaddy builds the CADDY_VERSION it ships.
FROM --platform=$BUILDPLATFORM docker.io/library/caddy:2.11.9-builder-alpine AS builder

ARG TARGETOS
ARG TARGETARCH

# renovate: datasource=go depName=github.com/lucaslorentz/caddy-docker-proxy/v2
ARG CADDY_DOCKER_PROXY_VERSION=v2.13.1
# caddy-dns/dynv6 has no releases, so it is pinned to a commit on its main branch.
ARG CADDY_DNS_DYNV6_COMMIT=71fad600afb29911aa04cbfd99f7d5d878c3bc48

RUN GOOS="$TARGETOS" GOARCH="$TARGETARCH" xcaddy build \
      --output /out/caddy \
      --with "github.com/lucaslorentz/caddy-docker-proxy/v2@${CADDY_DOCKER_PROXY_VERSION}" \
      --with "github.com/caddy-dns/dynv6@${CADDY_DNS_DYNV6_COMMIT}"

FROM docker.io/library/alpine:3.25

COPY --from=builder /out/caddy /bin/caddy

# Runs unprivileged: the binary only gets the capability to bind 80/443. The compose file adds
# the host's docker group so the proxy can read container labels.
# hadolint ignore=DL3018
RUN apk add --no-cache ca-certificates libcap \
    && setcap cap_net_bind_service=+ep /bin/caddy \
    && apk del libcap \
    && addgroup -S -g 10001 caddy \
    && adduser -S -D -H -u 10001 -G caddy caddy \
    && mkdir -p /config /data \
    && chown caddy:caddy /config /data

ENV XDG_CONFIG_HOME=/config \
    XDG_DATA_HOME=/data

USER 10001:10001

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD ["wget", "-qO", "/dev/null", "http://127.0.0.1:2019/config/"]

ENTRYPOINT ["/bin/caddy"]
CMD ["docker-proxy"]
