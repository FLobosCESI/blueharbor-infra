# Lab 06 · 6.2 · Clasificación de cargas por modelo de servicio

**Autor:** Felipe Lobos
**Fecha:** 2026-12-03

Para cada carga de BlueHarbor: el modelo elegido (IaaS, PaaS, DBaaS o SaaS), el proveedor, el motivo, las tareas que siguen siendo responsabilidad de BlueHarbor y el riesgo principal de la elección.

## Criterio de decisión

1. Si existe un servicio estándar que cubre la necesidad sin personalización → **SaaS**.
2. Si es código propio sin requisitos de sistema operativo → **PaaS**, o **DBaaS** si es una base de datos.
3. Si la aplicación exige un sistema operativo concreto, agentes propios o acceso de administrador → **IaaS**.
4. Si la carga ancla la identidad o el control de la red local → **se mantiene local**, con integración híbrida.

## Clasificación

| Carga | Modelo | Proveedor | Por qué | Sigue siendo trabajo de BlueHarbor | Riesgo |
|---|---|---|---|---|---|
| Correo y ofimática | **SaaS** | Microsoft 365 | Servicio estándar sin diferenciación; el proveedor opera servidores, parches, antispam y disponibilidad | 1. Altas, bajas y licencias de usuarios. 2. MFA y acceso condicional. 3. Retención y exportación de buzones | Dependencia del proveedor y de su modelo de licencias; una cuenta comprometida da acceso a correo y documentos a la vez |
| Aplicación web TrackIt | **PaaS** | Vercel (Hobby) | Aplicación web pequeña en Python, sin sistema operativo que gestionar; despliegue desde Git (6.4) | 1. Código y dependencias (`requirements.txt`). 2. Variables de entorno y secretos. 3. Accesos al proyecto y dominio | Límites del plan gratuito y uso no comercial; dependencia de la plataforma (*lock-in*) |
| Base de datos de TrackIt | **DBaaS** | Supabase (PostgreSQL, Free) | PostgreSQL gestionado: el proveedor opera motor, parches, disponibilidad y copias de la plataforma (6.5) | 1. Esquema y migraciones. 2. Políticas de seguridad por fila (RLS) y gestión de claves (`anon` frente a `service_role`). 3. Exportaciones y pruebas de restauración propias | El plan Free pausa los proyectos inactivos; una política RLS mal escrita expone los datos a la clave pública |
| Active Directory | **Local + identidad SaaS (híbrido)** | DC01 (Windows Server 2022) sincronizado con Microsoft Entra ID | DC01 sigue dando DNS, Kerberos y GPO a los equipos locales (Lab 02); Entra ID solo hace falta para el inicio de sesión en Microsoft 365 | 1. Operar, parchear y respaldar DC01. 2. Sincronización de identidades (Entra Connect) y su cuenta de servicio. 3. Grupos AGDLP y GPO | La sincronización une ambos mundos: comprometer AD local alcanza la nube. Además, DC01 es un punto único de fallo (no hay segundo DC) |
| Recursos compartidos de ficheros | **SaaS** | SharePoint / OneDrive (Microsoft 365) | Elimina el servidor de ficheros; aporta versiones y papelera, útiles contra el ransomware (riesgo 12 del `risk-register.md`) | 1. Rediseño de permisos (de NTFS + AGDLP a sitios y grupos). 2. Clasificación y uso compartido externo. 3. Migración y verificación de los datos de Finance | El modelo de permisos no se traslada 1:1; el uso compartido externo mal configurado expone documentos financieros |
| Software de contabilidad de Finance | **IaaS** | Máquina virtual en un hiperescalador (p. ej. Azure o AWS) o en el hipervisor local | Exige una versión concreta del sistema operativo: solo una VM permite fijarla | 1. Sistema operativo, parches y endurecimiento. 2. Instalación, licencias y actualizaciones del software. 3. Copias, cortafuegos y acceso remoto | Es el modelo con más responsabilidad propia: si la versión de SO exigida sale de soporte, la VM queda sin parches |
| Copias de seguridad | **Almacenamiento de objetos (IaaS de almacenamiento)** | Supabase Storage, bucket privado `backups` con API S3 (Lab 08.4), más copia fuera de línea | Almacenamiento barato y duradero, accesible por S3 desde los servidores; bucket privado sin políticas públicas | 1. Política 3-2-1 y programación de las copias. 2. Cifrado y custodia de las claves S3. 3. Pruebas periódicas de restauración (Lab 08.5) | Las claves S3 dan acceso a todas las copias; sin inmutabilidad, un atacante con esas claves puede borrarlas |
| Monitorización | **Autogestionado sobre IaaS** (y SaaS como alternativa) | Prometheus y Grafana en WEB01 (Lab 07.4); alternativa: Grafana Cloud | Mide los servidores locales sin enviar métricas fuera; es el diseño del Lab 07 | 1. Operar y actualizar Prometheus y Grafana. 2. Definir reglas de alerta y a quién avisan. 3. Retención y espacio en disco de las métricas | Si WEB01 cae, se cae también su propia monitorización: nadie avisa del fallo |

## Responsabilidad compartida

| Capa | Local / IaaS | PaaS / DBaaS | SaaS |
|---|---|---|---|
| Datos y accesos | BlueHarbor | BlueHarbor | BlueHarbor |
| Aplicación | BlueHarbor | BlueHarbor | Proveedor |
| Runtime y middleware | BlueHarbor | Proveedor | Proveedor |
| Sistema operativo | BlueHarbor | Proveedor | Proveedor |
| Virtualización, red y hardware | Proveedor (en IaaS) o BlueHarbor (local) | Proveedor | Proveedor |

Los **datos**, las **identidades** y los **accesos** son siempre responsabilidad de BlueHarbor, sea cual sea el modelo. Por eso los dos riesgos más altos del registro (password spraying y ransomware) siguen siendo nuestros aunque las cargas pasen a la nube.

## Checkpoint

- Ocho cargas clasificadas.
- Cada una con modelo, proveedor, justificación, tres responsabilidades propias y un riesgo.
