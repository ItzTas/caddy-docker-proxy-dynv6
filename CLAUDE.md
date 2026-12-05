# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# caddy-docker-proxy-dynv6

The image of Caddy with two plugins built in: `caddy-docker-proxy`, which reads the routes from
container labels, and `caddy-dns/dynv6`, which gets wildcard certificates through the ACME DNS-01
challenge on dynv6. The repository holds only the `Dockerfile`; CI builds it for amd64 and arm64
and publishes it to `ghcr.io/itztas/caddy-docker-proxy-dynv6`.

The image runs Caddy as user `10001:10001`. The binary has `cap_net_bind_service`, so it binds
80/443 without root. The host that runs it adds its docker group to the container so the proxy can
read the labels from the socket.

## Versions

- **The builder's tag is the Caddy version.** `xcaddy build` takes no version and builds the
  `CADDY_VERSION` the `caddy:<version>-builder-alpine` image ships, so moving that tag is the whole
  Caddy update.
- `CADDY_DOCKER_PROXY_VERSION` follows the module's releases. `caddy-dns/dynv6` has no releases,
  so `CADDY_DNS_DYNV6_COMMIT` holds a full commit SHA from its `main` branch.
- Renovate keeps all of these, the Alpine tag and the actions' SHAs current
  (`renovate.json`). It merges minor, patch and digest updates once the pull request's build
  passes, and leaves majors for review.
- The builder runs on `$BUILDPLATFORM` and cross-compiles with `GOOS`/`GOARCH`. Keep the Go build
  there: only the final stage's `RUN` goes through QEMU.

## Code

- **Comments are short and only where they explain something worth explaining.** Write none where
  the Dockerfile is obvious.
- **English everywhere**: comments, docs and commit messages.
- Image names are fully qualified (`docker.io/library/...`), so the build works under Podman too.
- `apk add` stays unpinned, with `# hadolint ignore=DL3018` above it: Alpine drops old package
  versions, and `ca-certificates` should be the newest.
- Actions are pinned by commit SHA with the version in a comment.

## Commands

```bash
make check                    # hadolint, trivy config, actionlint
make build                    # docker buildx build --platform linux/amd64,linux/arm64 .
git config core.hooksPath .githooks   # once per clone
```

The pre-commit hook runs `hadolint` and `trivy config`. The commit-msg hook enforces Conventional
Commits.

## Publishing

`.github/workflows/docker.yml` builds on every push and pull request and publishes on every run
that is not a pull request. Only the default branch moves `latest`; every published run also gets
a `sha-<short>` tag, which is the one to pin when rolling back.
