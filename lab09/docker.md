# Lab 09 - TrackIt containerised

## Image
- Base: python:3.12-slim (smaller than the full python image, no build toolchain).
- Build: docker build -t trackit:1.0.0 .
- Size: 211 MB on disk, 51.1 MB compressed content.

## Non-root execution
- useradd --create-home appuser, then USER appuser.
- Verified with docker exec trackit id -> uid=1000(appuser) gid=1000(appuser).

## Layer cache
- requirements.txt is copied and installed before app.py.
- After editing app.py, layers [2/6] WORKDIR, [3/6] COPY requirements.txt and
  [4/6] RUN pip install reported CACHED; only [5/6] COPY app.py and
  [6/6] RUN useradd were rebuilt.
- Reversing the order would invalidate the dependency install on every code change.

## Version resolution
- ENV APP_VERSION=1.0.0 in the Dockerfile overrides the default in app.py.
- /health returned 1.0.0 after editing the default to 1.0.2.
- Overriding at runtime (-e APP_VERSION=1.0.2) returned 1.0.2.

## Firewall note
- ufw is not present in the Codespace, so sudo ufw status cannot be run here.
- In the original WEB02 scenario the port stays reachable because Docker inserts
  its own rules in the DOCKER chain of iptables/nftables, evaluated before ufw,
  so publishing with -p opens the port without ufw authorising it.
## Exercise 9.2 · Compose a multi-container stack

`trackit/compose.yaml` runs TrackIt (`trackit:1.1.0`) with Redis (`redis:7-alpine`).
The web service sets `APP_VERSION=1.1.0` and `REDIS_HOST=cache`, publishes port
`8000:8000`, depends on `cache`, and uses `restart: unless-stopped`. Redis stores
`/data` in the named volume `redis-data` and enables AOF with
`redis-server --appendonly yes`.

### Visit counter and persistence

The counter was verified at `visits: 1`, `2`, `3`, and `4`. After
`docker compose down` followed by `docker compose up -d`, it continued at
`visits: 5`, confirming the Redis data survived because the named volume was kept.

After `docker compose down -v` followed by `docker compose up -d`, it returned to
`visits: 1`, because `-v` removed the named volume and its data.

### Restart policy

The `docker exec trackit-web-1 kill 1` test could not run: the container did not
have a `kill` executable available in its `PATH`. `docker kill trackit-web-1`
was then used from the Codespace, but it is a manual stop and does not trigger
`restart: unless-stopped`. Therefore, this test did not demonstrate an automatic
restart or a `restarts=1` result.
