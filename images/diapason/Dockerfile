# syntax=docker/dockerfile:1

# Diapason: an ear trainer for absolute and relative pitch (SvelteKit, static
# output, no server code). Caddy serves the files.
#
# Build context: a checkout of https://git.tomplanche.com/tom/diapason.
# Caddy listens on port 3000 with plain HTTP. The Caddy of the VPS adds HTTPS
# and the HSTS header.

FROM node:24-alpine AS build
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0 \
    CI=true
# pnpm comes from corepack, at the version of `packageManager` in package.json.
RUN corepack enable
WORKDIR /app
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN --mount=type=cache,id=pnpm-store,target=/root/.local/share/pnpm/store \
    pnpm install --frozen-lockfile
COPY . .
RUN pnpm build

FROM caddy:2-alpine
COPY --from=build /app/build /srv
# A path with no file is a page of the router: Caddy answers with index.html.
# Files with a hash in the name never change. All other files, the service
# worker included, must be checked at each visit, or an update would not
# arrive. The microphone is for this site only.
COPY <<'CADDYFILE' /etc/caddy/Caddyfile
{
	admin off
	auto_https off
}

:3000 {
	root * /srv
	encode zstd gzip
	try_files {path} /index.html
	file_server

	@immutable path /_app/immutable/*
	header @immutable Cache-Control "public, max-age=31536000, immutable"
	@mutable not path /_app/immutable/*
	header @mutable Cache-Control "no-cache"

	header {
		X-Content-Type-Options "nosniff"
		Referrer-Policy "no-referrer"
		Permissions-Policy "microphone=(self), camera=(), geolocation=()"
	}
}
CADDYFILE
# Run as nobody. Caddy writes a few small files in /data and /config.
RUN mkdir -p /data/caddy /config/caddy && chown -R 65534:65534 /data /config
USER 65534:65534
EXPOSE 3000
# A static file that the service worker also caches.
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:3000/manifest.webmanifest || exit 1
