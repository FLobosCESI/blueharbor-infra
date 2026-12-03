# Lab 06 · 6.4 · TrackIt en PaaS con Vercel

**Autor:** Felipe Lobos
**Fecha:** 2026-12-03 / 2026-12-04
**Código:** [`trackit/`](../trackit/) (app Flask) y [`cloud/platform/main.tf`](../cloud/platform/main.tf) (proyecto Vercel con Terraform)

## Resultado

| Comprobación | Resultado | Evidencia |
|---|---|---|
| Prueba local en el Codespace | `pytest`: `1 passed`; `/health` → `{"status":"ok","version":"1.0.0"}` | Sesión |
| Proyecto creado por Terraform | `vercel_project.trackit` (`bh-trackit-fl`, raíz `trackit`, rama `main`) y variable `APP_VERSION=1.1.0` (production y preview): `Apply complete! Resources: 2 added` | `evidence/paas-01-apply.txt` |
| Producción por HTTPS | `https://bh-trackit-fl.vercel.app/health` → `{"status":"ok","version":"1.1.0"}` | `evidence/paas-03-health.txt` |
| TLS | `HTTP/2 200`, `server: Vercel`, `strict-transport-security: max-age=63072000; includeSubDomains; preload` | `evidence/paas-04-https-headers.txt` |
| Preview de rama | Rama `preview-heading` (commit `6fb86cf`): despliegue `preview READY` con URL propia, protegido por Vercel Authentication (plan Hobby) | `evidence/paas-05-deployments.txt` |

**La versión viene de la plataforma, no del código.** El valor por defecto en `app.py` es `1.0.1`, pero producción muestra `1.1.0`: la variable de entorno que define Terraform tiene prioridad. Así se cambia la configuración sin tocar el código.

## Lo que no hicimos en Vercel

| Tarea | Lab 03 (WEB01, FreeBSD) | 6.3 (Terraform + Docker) | 6.4 (Vercel) |
|---|---|---|---|
| Instalar y parchear el sistema operativo | Nosotros: instalación, `freebsd-update`, hardening, Lynis | Imagen `nginx:1.27-alpine` elegida por nosotros | **Vercel** |
| Servidor web y runtime | Nosotros: nginx, `/srv/trackit`, permisos | Nosotros: contenedor nginx, puertos 8080+ | **Vercel** detecta Flask, instala `requirements.txt` y ejecuta la app |
| Certificado TLS y HSTS | Sin TLS (no hay CA en el lab; `HTTP-6710` abierto) | Sin TLS (`http://localhost`) | **Vercel**: certificado y HSTS automáticos en `*.vercel.app` |
| Escalado | Una VM; escalar = clonar (Lab 04) | `web_count` a mano | **Vercel**: funciones serverless que escalan solas, sin servidor permanente |
| Cortafuegos y exposición | Nosotros: PF, fail2ban, Suricata (Lab 05) | Docker publica puertos en el Codespace | **Vercel**: borde gestionado; solo se expone la app |
| Supervisión del proceso y logs | Nosotros: cron `bh-health`, syslog | `docker ps` | **Vercel**: logs de build y de ejecución en el panel |
| Despliegue | Copiar ficheros y reiniciar | `terraform apply` | `git push` → build y despliegue automáticos; una rama → preview |

**Lo que sigue siendo nuestro:** el código y sus dependencias, las variables de entorno y los secretos, quién tiene acceso al proyecto y al token, el dominio y los límites del plan Hobby (uso personal, no comercial).

## Incidencias y cómo se resolvieron

1. **`sensitive` obligatorio.** La versión actual del proveedor `vercel/vercel` exige `sensitive` en `vercel_project_environment_variable`. Se añadió `sensitive = false` porque `APP_VERSION` no es secreta.
2. **Bloque frente a atributo.** Como avisaba el workbook, `git_repository` se escribe como atributo (`git_repository = { … }`).
3. **Vercel no detectó Flask.** Los dos primeros despliegues tardaron 2-3 s y devolvían `NOT_FOUND`: Vercel publicó `trackit/` como estático. Se fijó `framework = "flask"` **en Terraform** y no en el panel, para que la configuración real no se desvíe del código (*drift*, 6.3).
4. **`Unexpected Identity Change`.** El proyecto se creó sin equipo en el proveedor y su identidad quedó con `team_id = null`. Al leerlo, Vercel devolvió el equipo Hobby `blueharbor` y Terraform se negó a continuar (fallo del proveedor). Solución: `team = "team_…"` en el bloque `provider`, `terraform state rm` de los dos recursos (sin borrarlos en Vercel) y `terraform import` con `team_id/project_id` y `team_id/project_id/env_id`. Los IDs se obtuvieron de la API de Vercel con el token, no a mano. Evidencia: `evidence/paas-02-apply-framework.txt`.

## Desviaciones

| ID | Workbook | Entorno real |
|---|---|---|
| D-21 | `provider "vercel" {}` | `provider "vercel" { team = "…" }` para evitar el fallo de identidad del proveedor |
| D-22 | Framework Preset a mano en el panel si no se detecta | `framework = "flask"` en Terraform |
| D-23 | Recurso de variable de entorno sin `sensitive` | `sensitive = false` obligatorio en la versión actual del proveedor |
| D-24 | `pip install` directo en el Codespace | Ubuntu 24.04 bloquea pip global (PEP 668): entorno virtual `~/venv-trackit` fuera del repositorio |
