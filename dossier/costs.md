# C.4 · Costos y teardown de BlueHarbor

**Autor:** Felipe Lobos
**Fecha del teardown:** 2026-12-23
**Fuentes:** `lab06/usage.md` (línea base 2026-12-03; cierre del Lab 06 2026-12-04), dashboards de Vercel y Supabase al cierre y GitHub Billing (lectura 2026-12-23). Este fichero no contiene secretos.

## Recursos eliminados

`terraform destroy` en `cloud/platform` (2026-12-23): proyecto Supabase, proyecto Vercel y 3 variables de entorno de Vercel.

| Recurso | Detalle |
|---|---|
| `supabase_project.trackit` | Proyecto `bh-trackit-dev`, región `eu-west-3`, organización slug `ingejpviwffnyduuwssl`, id `eundcddowlikatafamgr` |
| `vercel_project.trackit` | Proyecto `bh-trackit-fl`, repo `FLobosCESI/blueharbor-infra`, id `prj_W8bitLebnYUZXPb8M5aVNQlOgPnC` |
| `vercel_project_environment_variable.sb_key` | Variable de entorno del proyecto Vercel, id `1x0RDBLEU9S4nHHZ` |
| `vercel_project_environment_variable.version` | Variable de entorno del proyecto Vercel, id `1DeTCzvcsZo2fvui` |
| `vercel_project_environment_variable.sb_url` | Variable de entorno del proyecto Vercel, id `9uPOzzCyFHZe7MQY` |

## Verificación posterior

- Dashboard de Vercel (equipo `blueharbor`): sin proyectos; la página Usage no muestra consumo.
- Dashboard de Supabase (organización `blueharbor`): sin proyectos.
- Credenciales retiradas: token Vercel `bh-terraform` eliminado (Account Settings → Tokens), token Supabase `bh-terraform-4` revocado ("Successfully deleted access token"), secrets de Codespaces `VERCEL_API_TOKEN` y `SUPABASE_ACCESS_TOKEN` borrados ("There are no Codespace secrets").

- [x] Proyectos destruidos y verificados en los dashboards (2026-12-23)
- [x] Token Vercel `bh-terraform` revocado (Account Settings → Tokens)
- [x] Token Supabase `bh-terraform-4` revocado (Account → Access Tokens)
- [x] Secrets de Codespaces `VERCEL_API_TOKEN` y `SUPABASE_ACCESS_TOKEN` eliminados (GitHub → Settings → Codespaces → Secrets)

## Crédito usado

| Plataforma | Plan | Pagado | Uso registrado |
|---|---|---|---|
| GitHub (Codespaces) | Free | US$0.00 | ≈ US$5.94 brutos del 2026-12-01 al 2026-12-23; facturado US$0.00 (GitHub Settings → Billing and licensing → Usage, lectura 2026-12-23) |
| Vercel | Hobby | US$0.00 (sin tarjeta) | Última lectura con proyecto activo (2026-12-04, `lab06/usage.md`): Functions Storage 18.89 MB / 10 GB · Fluid Active CPU 1 s / 4 h · CDN Requests 40 / 1 M. Al cierre (2026-12-23): equipo sin proyectos y sin uso visible |
| Supabase | Free | US$0.00 (sin tarjeta) | Ciclo 2026-11-15 → 2026-12-15 con proyecto activo: Database Size 0.027 GB / 0.5 GB, resto en 0 (`lab06/usage.md`). Lectura de cierre (2026-12-23, organización sin proyectos): egress 0.29 GB / 5 GB · DB 0 / 500 MB · MAU 3 / 50 000 · File Storage 0.22 GB / 1 GB |

## Proyección a producción

Con tráfico real de clientes (estimación ×100 del Lab 06): ≈ 45 USD/mes — Vercel Pro (20 USD/mes por miembro) + Supabase Pro (desde 25 USD/mes, con 10 USD/mes de crédito de cómputo incluido). Detalle y supuestos en `lab06/usage.md`.

## Controles de coste

- Codespaces: límite de gasto en US$0 y Codespace detenido al terminar cada sesión.
- Vercel y Supabase: planes gratuitos sin tarjeta asociada.
- Tras el teardown no queda ningún recurso cloud en activo; no hay consumo futuro.
