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
