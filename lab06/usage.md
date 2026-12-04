# Lab 06 · 6.1 y 6.6 · Consumo de las plataformas cloud

**Autor:** Felipe Lobos
**Fecha de la línea base:** 2026-12-03, antes de crear ningún recurso del Lab 06

Valores iniciales, para comparar al final del lab (ejercicio 6.6) y en el cierre del curso (C.4).

## Dónde se mira el consumo

| Plataforma | Página | Plan |
|---|---|---|
| GitHub (Codespaces) | Settings → Billing and licensing → Overview / Usage | GitHub Free |
| Vercel | Dashboard → Usage (equipo `blueharbor`) | Hobby |
| Supabase | Organización `blueharbor` → Usage | Free |

## Línea base

### GitHub

| Concepto | Valor | Periodo |
|---|---|---|
| Uso medido bruto | US$0.02 | 2026-12-01 → 2026-12-31 |
| Descuento por uso incluido | US$0.02 | 2026-12-01 → 2026-12-31 |
| Importe a pagar | US$0.00 (sin próximo pago) | — |
| Codespace | `humble yodel`, 2 núcleos · 8 GB RAM · 32 GB | — |

Los US$0.02 corresponden al arranque del Codespace para comprobar los secrets. Quedan cubiertos por la cuota gratuita incluida.

### Vercel

| Concepto | Valor | Periodo |
|---|---|---|
| Proyectos | 0 | — |
| Fast Data Transfer | 0 B | 2026-11-02 → 2026-12-02 |
| Fast Origin Transfer | 0 B | 2026-11-02 → 2026-12-02 |
| CDN Requests | 0 | 2026-11-02 → 2026-12-02 |
| ISR Reads | 0 | 2026-11-02 → 2026-12-02 |

### Supabase

| Concepto | Valor |
|---|---|
| Organización | `blueharbor`, plan Free |
| Slug | `ingejpviwffnyduwssl` (variable `supabase_org` de Terraform) |
| Proyectos | Ninguno creado todavía (se crea en el 6.5) |
| Consumo de la organización | No se anotó antes del 6.5. Al no haber ningún proyecto, era 0; la primera medida real es la del 6.6 |

## Consumo al cierre del Lab 06 (6.6, 2026-12-04)

### GitHub (Codespaces)

| Día | Bruto | Facturado |
|---|---|---|
| 2026-12-01 | < US$0.01 | US$0 |
| 2026-12-02 | < US$0.01 | US$0 |
| 2026-12-03 | US$0.34 | US$0 |
| 2026-12-04 | US$0.20 | US$0 |
| **Total diciembre** | **≈ US$0.56** | **US$0** |

Los días 3 y 4 son las sesiones de Terraform del 6.3 al 6.5. Todo queda dentro de la cuota incluida de GitHub Free.

### Vercel (últimos 30 días, plan Hobby)

| Concepto | Uso | Límite Hobby |
|---|---|---|
| Functions Storage | 18.89 MB | 10 GB |
| Fluid Active CPU | 1 s | 4 h |
| CDN Requests | 40 | 1 M |

Un proyecto: `bh-trackit-fl`, con producción en `main` y un preview en `preview-heading`.

### Supabase (proyecto `bh-trackit-dev`, ciclo 2026-11-15 → 2026-12-15, plan Free)

| Concepto | Uso |
|---|---|
| Database Size | 0.027 GB (cuota Free: 0.5 GB) |
| Egress / Cached Egress | 0 GB |
| Monthly Active Users | 0 |
| Storage Size | 0 GB |
| Realtime, Edge Functions, Log Query | 0 |

## Estimación con 100 veces más tráfico

| Concepto | Hoy | × 100 | ¿Cabe en el plan gratuito? |
|---|---|---|---|
| CDN Requests de Vercel | 40 | 4 000 | Sí (1 M) |
| CPU de funciones de Vercel | 1 s | ≈ 100 s | Sí (4 h) |
| Egress de Supabase | 0 GB | ≈ 0 GB | Sí |
| Tamaño de la base de datos | 0.027 GB | No depende del tráfico, sino de los datos | Sí |

Por volumen, 100 veces el tráfico del lab sigue dentro de las cuotas gratuitas. Lo que obliga a cambiar de plan no es el volumen, son las condiciones de uso:

- **Vercel Hobby** es solo para uso personal y no comercial. TrackIt para clientes de BlueHarbor necesita **Pro: 20 USD/mes por miembro** ([vercel.com/pricing](https://vercel.com/pricing), consultado 2026-12-04).
- **Supabase Free** pausa el proyecto tras una semana sin actividad. Un servicio para clientes necesita **Pro: desde 25 USD/mes por organización**, que incluye 10 USD/mes de crédito de cómputo y cubre la instancia más pequeña ([supabase.com/pricing](https://supabase.com/pricing), [billing FAQ](https://supabase.com/docs/guides/platform/billing-faq), consultados 2026-12-04).
- **GitHub Codespaces** no depende del tráfico: es la herramienta de trabajo, no la producción.

**Estimación: unos 45 USD/mes** (Vercel Pro con 1 miembro + Supabase Pro), más 20 USD por cada miembro adicional del equipo en Vercel. Si el tráfico real fuera mucho mayor que 100 veces el del lab, se pagarían también los excesos sobre las cuotas de Pro según las mismas páginas de precios.

## Controles de coste

- GitHub: Codespace detenido al terminar cada sesión; tiempo de inactividad por defecto de 30 min y límite de gasto de Codespaces en US$0 (Lab 00.4).
- Vercel: plan Hobby, sin tarjeta; no se activan Pro, Token Pass ni complementos.
- Supabase: plan Free, sin tarjeta; un único proyecto en el Lab 06, que se destruye en la C.4.

## Secretos

Los tokens `VERCEL_API_TOKEN` y `SUPABASE_ACCESS_TOKEN` son secrets de Codespaces con acceso solo a `blueharbor-infra`. No aparecen en ningún fichero del repositorio. Comprobación en el Codespace:

```sh
test -n "$VERCEL_API_TOKEN" && echo "Vercel token present"
test -n "$SUPABASE_ACCESS_TOKEN" && echo "Supabase token present"
```

| Token | Ámbito | Caducidad |
|---|---|---|
| Vercel `bh-terraform` | Cuenta Hobby `blueharbor` | 30 días |
| Supabase `bh-terraform-4` | Organización `blueharbor`. Lectura: Organizations, Projects (account-wide), API keys, API key secrets, Add-ons. Lectura y escritura: Organization projects, Project settings | 30 días |

## Desviaciones

| ID | Workbook | Entorno real |
|---|---|---|
| D-17 | Organización de Supabase `bh-<iniciales>` | Organización `blueharbor`; Terraform usa el slug, no el nombre |
| D-18 | Token de Supabase clásico con acceso a toda la cuenta | Token con permisos por organización y mínimo privilegio (pantalla nueva de Supabase) |
