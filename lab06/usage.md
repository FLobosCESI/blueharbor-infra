# Lab 06 · 6.1 · Consumo de las plataformas cloud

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
| Consumo de la organización | Pendiente de anotar desde la página Usage antes del 6.5 |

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
| Supabase `bh-terraform` | Organización `blueharbor`. Lectura: Organizations, Projects (account-wide). Lectura y escritura: Organization projects, Project settings | 30 días |

## Desviaciones

| ID | Workbook | Entorno real |
|---|---|---|
| D-17 | Organización de Supabase `bh-<iniciales>` | Organización `blueharbor`; Terraform usa el slug, no el nombre |
| D-18 | Token de Supabase clásico con acceso a toda la cuenta | Token con permisos por organización y mínimo privilegio (pantalla nueva de Supabase) |
