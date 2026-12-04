# Lab 06 · 6.6 · Comparación de proveedores

**Autor:** Felipe Lobos
**Fecha de consulta de las fuentes:** 2026-12-04

Cuatro proveedores: dos plataformas para desarrolladores que ya usamos en el lab (**Vercel**, **Supabase**), un hiperescalador estadounidense (**AWS**) y un proveedor europeo (**OVHcloud**).

## 1. Hechos por proveedor

| Criterio | Vercel | Supabase | AWS | OVHcloud |
|---|---|---|---|---|
| **VM** | No | No | Sí (EC2) | Sí (Public Cloud instances) |
| **PaaS web** | Sí (núcleo del producto) | No (solo Edge Functions) | Sí (varios servicios gestionados) | Parcial |
| **PostgreSQL gestionado** | No propio (integraciones del marketplace) | Sí (núcleo del producto) | Sí (RDS / Aurora) | Sí (Managed Databases) |
| **Almacenamiento de objetos** | Sí (Vercel Blob) | Sí (Storage, API S3, Lab 08) | Sí (S3) | Sí (Object Storage) |
| **Kubernetes gestionado** | No | No | Sí (EKS) | Sí (Managed Kubernetes) |
| **Región en Francia / UE** | Funciones configurables en Europa; plataforma y facturación en EE. UU. | Sí: el proyecto del lab está en `eu-west-3` (París) [S7] | Sí: región Europa (París), 3 zonas de disponibilidad [S10] | Sí: centros propios en Francia (Roubaix, Gravelines, Estrasburgo) [S12] |
| **Oferta gratuita para aprender** | Hobby gratis, solo uso personal no comercial [S1] | Free: 2 proyectos activos, pausa tras 1 semana inactivo [S4] | Hasta 200 USD en créditos durante un máximo de 6 meses (100 al registrarse + hasta 100 más) [S8] | 200 € / US$ de crédito durante 1 mes para el primer proyecto de Public Cloud [S13] |
| **¿Pide tarjeta?** | No (comprobado al crear la cuenta) | No (comprobado al crear la organización) | Ambiguo: la página *Start here* dice que la mayoría de cuentas nuevas no la necesitan [S9]; una versión del FAQ aún la exige | Sí: medio de pago antes de la prueba [S14] |
| **Jurisdicción** | EE. UU. (Vercel Inc.) | EE. UU. (Supabase Inc.) | EE. UU. (Amazon Web Services Inc.) | Francia / UE (OVH Groupe SA) |
| **Certificaciones verificables** | ISO/IEC 27001:2022 y SOC 2 Type 2 [S3] | ISO/IEC 27001:2022 (desde abril 2026) y SOC 2 Type 2 [S6] | Región de París: ISO 27001/27017/27018, SOC 1-3, PCI DSS, HDS [S11]. Sin SecNumCloud | ISO 27001; **SecNumCloud** (ANSSI) en Hosted Private Cloud desde 2020 [S12]; la plataforma pública SNC aún en proceso de cualificación [S15] |
| **Proveedor de Terraform** | `vercel/vercel` (usado en 6.4) | `supabase/supabase` (usado en 6.5) | `hashicorp/aws` | `ovh/ovh` |

Las filas de servicios y de Terraform de AWS y OVHcloud se basan en el catálogo público de cada proveedor y en el Terraform Registry. No se comprobaron uno a uno en esta sesión; conviene verificarlos antes de una decisión real.

## 2. Matriz ponderada

Puntuación de 1 (malo) a 5 (excelente). Pesos según las necesidades de BlueHarbor: una empresa logística francesa con datos financieros y de Active Directory, con cargas que van del PaaS (TrackIt) a la IaaS (software de Finance, ver `service-models.md`).

| Criterio | Peso | Vercel | Supabase | AWS | OVHcloud |
|---|---|---|---|---|---|
| Cobertura de servicios (VM, PaaS, Postgres, objetos, Kubernetes) | 25 % | 2 | 2 | 5 | 4 |
| Región en Francia / UE | 20 % | 3 | 4 | 5 | 5 |
| Jurisdicción y soberanía | 15 % | 2 | 2 | 2 | 5 |
| Certificaciones verificables | 15 % | 4 | 4 | 4 | 5 |
| Oferta gratuita sin tarjeta | 10 % | 5 | 5 | 3 | 2 |
| Proveedor de Terraform maduro | 15 % | 5 | 4 | 5 | 4 |
| **Total ponderado (sobre 5)** | 100 % | **3,25** | **3,30** | **4,20** | **4,30** |

Notas de puntuación:
- **Supabase, Terraform: 4.** Funciona, pero en el 6.5 hicieron falta varios permisos no documentados en el token (`api_gateway_keys_read`, `infra_add_ons_read`) y la importación de un proyecto huérfano.
- **Vercel, Terraform: 5,** pese al fallo de identidad del proveedor del 6.4: la solución (`team` en el proveedor) fue rápida y queda en el código.
- **AWS, jurisdicción: 2.** Aunque los datos estén en París, la empresa está sujeta a la legislación de EE. UU. Por eso existe SecNumCloud, que exige inmunidad frente a leyes extraterritoriales no europeas [S12].

## 3. Recomendación

1. Para **aprender y para el entorno de desarrollo**, mantener **Vercel + Supabase**: gratis, sin tarjeta, todo con Terraform y en producción en minutos (6.4 y 6.5).
2. Para **producción**, Vercel Hobby no sirve: es de uso personal y no comercial [S1]. Y el plan Free de Supabase pausa los proyectos [S4].
3. Si la prioridad es la **soberanía** (datos financieros, AD, posibles clientes públicos), **OVHcloud** es la mejor opción: Francia, jurisdicción europea y SecNumCloud.
4. Si la prioridad es la **amplitud de servicios y el ecosistema**, **AWS París** gana en cobertura, pero queda bajo jurisdicción de EE. UU.
5. Propuesta: TrackIt y su base de datos en **Vercel Pro + Supabase Pro** a corto plazo, y migrar a **OVHcloud** (o adoptar un modelo híbrido) las cargas con datos sensibles: Finance y AD.

## 4. Fuentes (consultadas el 2026-12-04)

| ID | Fuente |
|---|---|
| S1 | Vercel, *Pricing*: Hobby para uso personal no comercial; Pro a 20 USD/mes por miembro. https://vercel.com/pricing |
| S2 | Vercel, *Hobby Plan*. https://vercel.com/docs/plans/hobby |
| S3 | Vercel, *Is Vercel ISO 27001 certified?* / *Security & Compliance*. https://vercel.com/kb/guide/is-vercel-iso-27001-certified · https://vercel.com/docs/security/compliance |
| S4 | Supabase, *Pricing*: Free (2 proyectos activos, pausa tras 1 semana), Pro desde 25 USD/mes. https://supabase.com/pricing |
| S5 | Supabase, *Billing FAQ / Compute*: el Pro incluye 10 USD/mes de crédito de cómputo. https://supabase.com/docs/guides/platform/billing-faq |
| S6 | Supabase, *Supabase is now ISO 27001 certified* (22/04/2026) y *Compliance*. https://supabase.com/blog/supabase-is-now-iso-27001-certified · https://supabase.com/docs/guides/platform/compliance |
| S7 | Evidencia propia: `lab06/evidence/db-01-apply.txt` y la consulta a la API (`bh-trackit-dev eu-west-3 ACTIVE_HEALTHY`) |
| S8 | AWS, *Free Tier*: 100 USD al registrarse, hasta 100 más, plan gratuito de hasta 6 meses. https://aws.amazon.com/free/ |
| S9 | AWS, *Start here*: "Most new customers will not be required to provide a payment method". https://aws.amazon.com/start-here/ |
| S10 | AWS, *Europe digital sovereignty FAQ*: región de París con 3 zonas de disponibilidad. https://aws.amazon.com/compliance/europe-digital-sovereignty/faq/ |
| S11 | AWS, *La Région AWS Europe (Paris)*: ISO 27001/27017/27018, SOC, PCI DSS, HDS. https://aws.amazon.com/fr/paris |
| S12 | OVHcloud, *SecNumCloud-qualified solutions* / *ANSSI SecNumCloud*. https://www.ovhcloud.com/en-ie/enterprise/products/hosted-private-cloud/secnumcloud-qualified/ · https://www.ovhcloud.com/en/compliance/secnumcloud/ |
| S13 | OVHcloud, *Public Cloud free trial*: crédito de 200, válido 1 mes. https://www.ovhcloud.com/en/public-cloud/free-trial/ |
| S14 | OVHcloud, *Public Cloud free trial* (FAQ): medio de pago obligatorio. https://www.ovhcloud.com/en-ca/public-cloud/free-trial/ |
| S15 | OVHcloud, *SecNumCloud*: "SNC Cloud Platform is currently undergoing the SecNumCloud qualification process". https://www.ovhcloud.com/asia/secnumcloud/ |
