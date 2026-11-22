# Lab 05 · 5.1 · Map assets, threats and controls

Registro de activos y riesgos de BlueHarbor, construido a partir de lo desplegado en los Labs 01 a 04.

## Alcance

Activos incluidos: DC01, WEB01, WEB02, los tres switches de Packet Tracer (SW-DIST, SW-ACC1, SW-ACC2), el recurso compartido de Finance, el repositorio Git y los tokens de la nube.

Activos excluidos: STOR01, que se construye en el Lab 08 y todavía no existe; y los equipos de usuario, que no forman parte de la infraestructura desplegada.

Los switches son los del modelo `lab01/bh-hq.pkt`, no equipos físicos.

## Escala

Confidencialidad, integridad y disponibilidad: 1 bajo, 2 medio, 3 alto.

Probabilidad e impacto: 1 bajo, 2 medio, 3 alto, 4 crítico. Riesgo = probabilidad × impacto, de 1 a 16.

## Inventario de activos

| Activo | Descripción | C | I | A |
| --- | --- | --- | --- | --- |
| DC01 | Controlador de dominio `blueharbor.internal`, DNS y recurso de Finance | 3 | 3 | 3 |
| WEB01 | Servidor Ubuntu 24.04, 10.10.20.20, SSH en el puerto 2220 | 2 | 3 | 3 |
| WEB02 | Clon enlazado de WEB01, 10.10.20.21, SSH en el puerto 2221 | 2 | 2 | 2 |
| SW-DIST | Switch de distribución, gestión en 10.10.99.11 | 2 | 3 | 3 |
| SW-ACC1 | Switch de acceso de Users, gestión en 10.10.99.12 | 2 | 2 | 3 |
| SW-ACC2 | Switch de acceso de Admins y Servers, gestión en 10.10.99.13 | 2 | 2 | 3 |
| Finance share | Recurso compartido de contabilidad en DC01, permisos AGDLP | 3 | 3 | 2 |
| Git repository | `blueharbor-infra` en GitHub, público | 3 | 3 | 2 |
| Cloud tokens | Tokens de Vercel y Supabase para Terraform | 3 | 3 | 1 |

## Registro de riesgos

Ordenado de mayor a menor riesgo.

| Activo | C | I | A | Amenaza | L | Impacto | Riesgo | Control existente | Control a añadir |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| DC01 | 3 | 3 | 3 | Password spraying contra cuentas del dominio desde la VLAN de Users | 3 | 4 | 12 | Bloqueo de cuenta tras 5 intentos por GPO y política de contraseñas | MFA para administradores y alerta sobre los eventos 4625 y 4740 |
| Finance share | 3 | 3 | 2 | Ransomware que cifra el recurso compartido usando una cuenta de usuario legítima | 3 | 4 | 12 | Grupos AGDLP y permisos NTFS por departamento | Copia inmutable fuera de línea, prueba de restauración y filtrado de extensiones con FSRM |
| SW-DIST | 2 | 3 | 3 | Acceso a la interfaz de gestión desde la VLAN de Users | 3 | 3 | 9 | VLAN 99 dedicada, SSH versión 2 y `login local` | ACL `USERS-IN` que deniega 10.10.30.0/24 hacia 10.10.99.0/24 y `access-class 10` en las líneas vty |
| Cloud tokens | 3 | 3 | 1 | Token de Vercel o Supabase publicado en el repositorio o en una captura | 2 | 4 | 8 | Ninguno, el Lab 06 todavía no se ha ejecutado | Secrets de Codespaces, `.gitignore` para `*.tfstate` y `*.tfvars`, secret scanning con push protection |
| WEB01 | 2 | 3 | 3 | Fuerza bruta SSH contra el puerto 2220 desde la red de servidores | 4 | 2 | 8 | `ufw` activo, autenticación por clave y cuenta `opsadmin` con sudo | `fail2ban` con `maxretry = 4`, Suricata sobre la interfaz de servicio y registro de `ufw` |
| Git repository | 3 | 3 | 2 | Push no autorizado o reescritura del historial en `main` | 2 | 3 | 6 | Repositorio público y 2FA en la cuenta de GitHub | Ruleset que protege `main`, commits firmados y secret scanning |

## Lectura del registro

Los dos riesgos de 12 son los que hay que tratar primero: ambos afectan a DC01 y al recurso de Finance, que son los únicos activos con confidencialidad 3 y disponibilidad alta a la vez. El riesgo de los switches es de segmentación y se cierra en el ejercicio 5.2 con la ACL `USERS-IN`. El de los tokens es el único sin ningún control desplegado, porque depende del Lab 06.

El riesgo de WEB01 tiene probabilidad 4 porque el puerto SSH está expuesto a toda la red de servidores y no hay límite de intentos; el impacto es 2 porque el servidor es un clon y se puede reconstruir desde el snapshot `base-hardened`.

## Checkpoint

- Nueve activos puntuados en confidencialidad, integridad y disponibilidad.
- Seis riesgos ordenados de mayor a menor, cada uno con control existente y control propuesto.
- El registro está committeado en `lab05/risk-register.md`.
