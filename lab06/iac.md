# Lab 06 · 6.3 · Infraestructura como código con Terraform

**Autor:** Felipe Lobos
**Fecha:** 2026-12-03
**Entorno:** GitHub Codespace `humble yodel` (Ubuntu 24.04, docker-in-docker), Terraform v1.17.2, proveedor `kreuzwerker/docker` `~> 3.0` (versión exacta fijada en `.terraform.lock.hcl`)
**Código:** [`cloud/lab-infra/main.tf`](../cloud/lab-infra/main.tf)

## Qué describe el código

| Recurso | Cantidad | Detalle |
|---|---|---|
| `docker_network.bh` | 1 | Red `bh-<env>-net` |
| `docker_image.nginx` | 1 | `nginx:1.27-alpine`, `keep_locally = true` |
| `docker_container.web` | `var.web_count` (2 por defecto) | `bh-web-<env>-<n>`, puerto 80 publicado en `8080 + n`, etiqueta `owner` |

Variables: `env` (validada: `dev`, `test` o `prod`), `web_count` y `owner` (obligatoria, sin valor por defecto). Salida: `urls`, una URL por contenedor.

## Ciclo ejecutado

| # | Acción | Comando | Resultado | Evidencia |
|---|---|---|---|---|
| 1 | Inicializar y validar | `terraform init`, `terraform fmt && terraform validate` | Proveedor instalado, `.terraform.lock.hcl` creado, `Success! The configuration is valid.` | Sesión |
| 2 | Crear | `terraform apply -var owner=fl` | `Plan: 4 to add` → `Apply complete! Resources: 4 added` | `evidence/tf-01-apply.txt` |
| 3 | Comprobar | `curl -s localhost:8080`, `terraform state list` | `Welcome to nginx!`; 4 recursos en el estado (`web[0]`, `web[1]`, imagen, red) | `tf-02-curl.txt`, `tf-03-state-list.txt` |
| 4 | Cambiar el estado deseado | `plan`/`apply` con `-var web_count=3` | `Plan: 1 to add, 0 to change, 0 to destroy` → `1 added` | `tf-04-plan-3.txt`, `tf-05-apply-3.txt` |
| 5 | Drift provocado | `docker rm -f bh-web-dev-1` y `terraform plan` | `docker_container.web[0] will be created`, `Plan: 1 to add` | `tf-06-drift-plan.txt` |
| 6 | Reparar el drift | `terraform apply` | `1 added`; vuelven a existir 3 contenedores | `tf-07-drift-apply.txt` |
| 7 | Barrera de validación | `terraform plan -var env=qa` | Falla antes de planificar: `env must be dev, test or prod.` (`main.tf:16`) | `tf-08-validation.txt` |
| 8 | Leer el estado | `terraform show` | Atributos reales: `bh-web-dev-1`, IP `172.18.0.3`, red `bh-dev-net`, hostname, IDs | `tf-09-show.txt` |
| 9 | Destruir | `terraform destroy` | `Plan: 0 to add, 0 to change, 5 to destroy` → `Destroy complete! Resources: 5 destroyed`; `docker ps` sin contenedores `bh-web` | `tf-10-destroy.txt` |

## Lecturas

**Declarativo.** Al pasar de 2 a 3 contenedores, Terraform no recrea nada: compara el estado deseado con el registrado y añade solo `web[2]`. El código describe el *qué*, no el *cómo*.

**Drift.** El contenedor borrado a mano no lo detecta Docker ni avisa nadie. Lo descubre el siguiente `terraform plan`, que refresca el estado contra la realidad y propone recrearlo. En producción, un `plan` periódico (por ejemplo en CI) es la forma de detectar cambios hechos fuera de Terraform.

**Validación.** La regla `validation` de `var.env` corta el error antes de tocar ninguna infraestructura. Es una barrera barata contra nombres de entorno inventados.

**Destroy.** Se destruyen 5 recursos y no 4, porque en ese momento había 3 contenedores más la red y la imagen.

## Por qué el estado está en `.gitignore`

`terraform.tfstate` es la memoria de Terraform: guarda cada recurso con **todos sus atributos reales**. Aquí son IDs de contenedor, IPs internas, hostnames y etiquetas (`tf-09-show.txt`), y con proveedores cloud incluye además **contraseñas de bases de datos, claves y tokens en texto plano**. Por eso:

1. **Confidencialidad.** El repositorio es público: subir el estado publicaría cualquier secreto que contenga. El `.gitignore` del Lab 00 excluye `*.tfstate`, `*.tfstate.*`, `*.tfvars` y `.terraform/`.
2. **Integridad.** El estado cambia en cada `apply`. Si dos personas lo versionan y lo fusionan en Git, se corrompe o queda desfasado, y Terraform podría crear duplicados o borrar recursos ajenos.
3. **Bloqueo.** Git no impide que dos `apply` corran a la vez. Un backend remoto (S3 con bloqueo, Terraform Cloud o similar) sí bloquea el estado y lo cifra en reposo. Es lo que se usaría en un equipo real.

En este laboratorio el estado vive solo en el Codespace. Se puede perder sin consecuencias porque todo lo creado es desechable.

## Por qué el lock file sí va a Git

`.terraform.lock.hcl` fija la **versión exacta y los hashes** del proveedor descargado. Versionarlo garantiza que cualquiera que haga `terraform init` (otro alumno, otro Codespace, la CI) use el mismo binario verificado. No contiene secretos.

## Desviaciones

| ID | Workbook | Entorno real |
|---|---|---|
| D-19 | `apply` y `destroy` interactivos | La primera ejecución fue interactiva (`yes`). La repetición para capturar evidencias usó `-auto-approve` y `tee` para guardar la salida completa. Aceptable solo en un entorno desechable |
| D-20 | Terminal del Codespace en el navegador | Sesión SSH desde Git Bash con `gh codespace ssh` (se añadió la feature `sshd` al `devcontainer.json`) |
