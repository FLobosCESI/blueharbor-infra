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

## Ejercicio 9.3 — Pipeline CI/CD con GitHub Actions

### Objetivo

Automatizar en cada push a `main` la ejecución de las pruebas de TrackIt y la publicación de la imagen en el registro de contenedores de GitHub (`ghcr.io`), de modo que la imagen desplegada en el Ejercicio 9.4 proceda siempre de un commit que pasó los tests.

### Workflow

Archivo `.github/workflows/ci.yml`, con dos jobs encadenados:

- `test`: se ejecuta en `ubuntu-latest` con `actions/checkout@v4` y `actions/setup-python@v5` (Python 3.12), instala `requirements.txt` más `pytest` y lanza `pytest -q` con `working-directory: trackit`.
- `build`: depende de `test` mediante `needs: test`, solo corre en eventos `push` (`if: github.event_name == 'push'`), se autentica en `ghcr.io` con `docker/login-action@v3` usando `github.actor` y `secrets.GITHUB_TOKEN`, y construye y publica con `docker/build-push-action@v6` usando `context: trackit` y `push: true`.

Disparadores: `push` a `main` limitado por `paths` a `trackit/**` y al propio `.github/workflows/ci.yml`, y `pull_request` limitado a `trackit/**`.

Permisos declarados: `contents: read` y `packages: write`, necesarios para publicar el paquete en `ghcr.io`.

Etiquetas publicadas:

- `ghcr.io/floboscesi/trackit:${{ github.sha }}`
- `ghcr.io/floboscesi/trackit:latest`

### Resultado de la ejecución

Run nº 2, id `50188093188`, commit `f9bbfbfbfe38a9e5848abf1c9f1a1df9f9836140`, mensaje `Lab 09: fix CI workflow indentation`, evento `push`, conclusión `success`.

- `test`: 9 s.
- `build`: 23 s.

El run nº 1 (`50186747668`, commit `0be3a7c`) terminó en `failure` por la indentación inválida del YAML; el run nº 2 lo sustituye con el archivo corregido.

### Verificación de la imagen publicada

Autenticación en el registro reutilizando el token de `gh`:

```bash
gh auth token | docker login ghcr.io -u FlobosCESI --password-stdin



docker pull ghcr.io/floboscesi/trackit:latest
docker pull ghcr.io/floboscesi/trackit:f9bbfbfbfe38a9e5848abf1c9f1a1df9f9836140
```
Ambas descargas devuelven el mismo digest:

```
sha256:d4e02aa9430b70e664f277cdb81b6e423c64d26bec32aa611a826afea221c1e2
```

Eso demuestra que `latest` y la etiqueta por SHA apuntan a la misma imagen, construida desde el commit que pasó `test`.

### Etiquetas OCI ausentes

`docker image inspect ghcr.io/floboscesi/trackit:latest --format '{{json .Config.Labels}}'` devuelve `null`: la imagen no lleva ninguna etiqueta OCI. No es un fallo del pipeline, sino que `trackit/Dockerfile` no declara ninguna instrucción `LABEL`, así que `build-push-action` no tiene nada que rellenar. La trazabilidad commit-imagen se garantiza por la etiqueta con el SHA completo, no por `org.opencontainers.image.revision`.

### Trampas encontradas

- Indentación del YAML: una escalera de espacios desplaza las claves y GitHub rechaza el workflow. Se corrigió reescribiendo el archivo completo.
- Duplicación por copiar y pegar: el archivo quedó con el bloque repetido y hubo que vaciarlo y recrearlo.
- Heredoc en la terminal del Codespace: el delimitador debe ir entre comillas (`<<'EOF'`) para que `${{ github.sha }}` no se expanda, y el `EOF` final debe quedar solo, sin espacios delante.
- Pegado largo en la terminal: el bloque se corta a media sección y deja una cerca de código sin cerrar; conviene verificar con `tail` y con `grep -c '^```'` después de cada pegado.
