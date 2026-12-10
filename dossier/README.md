# BlueHarbor — Dossier técnico

Documentación de la infraestructura del caso BlueHarbor (CESI International — 2026 Cloud Computing & DevOps).
Se actualiza al cierre de cada lab.

## Architecture

### Máquinas virtuales

Estado desde el 2026-12-10. Las VMs originales se perdieron al migrarlas a un HDD externo (D-25, `lab07/orchestration.md`) y se reconstruyeron.

| VM | Rol | Sistema | IP | RAM | Estado |
|---|---|---|---|---|---|
| WEB01 | Nodo de control Ansible, web, Prometheus, Grafana, colector rsyslog | GhostBSD 26.3 (FreeBSD 15.1-RELEASE-p6), escritorio desactivado | 10.10.20.20 | 4 GB | Operativa |
| WEB02 | Web, emisor de logs | Clon completo de WEB01 | 10.10.20.21 | 2 GB | Operativa |
| DC01 | Controlador de dominio, DNS | Windows Server 2022 | 10.10.20.10 | — | **Eliminada, no se recrea.** El único uso restante (iSCSI en el Lab 08) se hace con WEB02, alternativa prevista por el workbook |

Hipervisor: VMware Workstation sobre Windows. WEB01 y WEB02 están en el disco interno del anfitrión (`C:\Users\Felipe\Documents\Virtual Machines\`); las VMs nuevas de labs siguientes (STOR01) van al HDD externo `D:\VMs\`. Usuario de administración `opsadmin` (grupo `wheel`, shell bash); la configuración de los dos hosts se aplica con Ansible desde WEB01 (`ansible/`).

### Red

Red NAT de VMware, 10.10.20.0/24:

| Dirección | Función |
|---|---|
| 10.10.20.1 | Adaptador virtual del anfitrión (origen de las sesiones de administración) |
| 10.10.20.2 | Gateway NAT real de la VLAN 20 |

Ver D-01 y D-03 en `lab05/exposure.md`.

El acceso SSH desde el anfitrión es directo a 10.10.20.20:22 y 10.10.20.21:22. Los reenvíos `127.0.0.1:2220` y `127.0.0.1:2221` de la NAT Network de VirtualBox ya no aplican.

### Seguridad de red y detección (Lab 05)

> **Histórico.** Estos controles se aplicaron en las VMs originales y **no existen en las reconstruidas** (ver Riesgos). Hoy el firewall es ipfw gestionado por Ansible (`ansible/templates/ipfw.rules.j2`).

| Control | Host | Configuración |
|---|---|---|
| PF | WEB01, WEB02 | `block drop in log all`; entrada permitida solo para ssh, http e icmp desde 10.10.20.0/24; registro en `/var/log/pflog` |
| Suricata 8.0.7 | WEB01 | Captura pcap en `em0`, `HOME_NET` 10.10.20.0/24 y 172.16.30.0/24, ET Open más `local.rules` (53 602 reglas) |
| fail2ban | WEB01 | Jail `sshd`, `maxretry 4`, `findtime 10m`, `bantime 15m`, bloqueo en el ancla PF `f2b/sshd` (tabla `f2b-sshd`) |
| ACL `USERS-IN` y ACL 10 | R-HQ, switches | Users sin acceso a Admins ni Management; SSH a los switches solo desde Admins (`lab05/segmentation.md`) |

### Almacenamiento y particionado de WEB01

> **Histórico** (VM original). Las VMs reconstruidas usan ZFS (`zfs_enable=YES`), disco de 30 GB.

UFS sobre GPT, disco `ada0`:

| Partición | Punto de montaje | Tamaño |
|---|---|---|
| ada0p1 | EFI | 260M |
| ada0p2 | / | 24G |
| ada0p3 | swap | 1G |

`/home`, `/tmp` y `/var` viven dentro de `ada0p2`; no hay particiones separadas.

### Snapshots

> **Histórico.** Estos snapshots se perdieron con las VMs originales.

| Snapshot | VM | UUID | Contenido |
|---|---|---|---|
| dc01-clean | DC01 | — | DC01 recién instalado y promovido |
| base-hardened | WEB01 | c05de4c6-c9f6-4beb-bf73-9308adbf79e1 | WEB01 tras el hardening del Lab 03 |

`base-hardened` es la base para el clon enlazado que crea WEB02 en el Exercise 4.2.

### Vista cloud (Lab 06)

```
 PC (Git Bash) ──gh codespace ssh──> Codespace "humble yodel"
                                      │  repo blueharbor-infra
                                      │  Terraform 1.17 (state local)
                                      │  secrets: VERCEL_API_TOKEN, SUPABASE_ACCESS_TOKEN
                                      ├──API──> Vercel  (equipo blueharbor, Hobby)
                                      │          proyecto bh-trackit-fl, root trackit/, Flask
                                      └──API──> Supabase (org blueharbor, Free)
                                                 proyecto bh-trackit-dev, eu-west-3 (París)

 GitHub (main) ──push──> Vercel: build y despliegue de producción
 GitHub (otra rama) ──push──> Vercel: despliegue de preview
```

| Componente | Modelo | Gestionado con |
|---|---|---|
| Codespace | Entorno de trabajo (PaaS de desarrollo) | GitHub |
| `bh-trackit-fl` | PaaS web | Terraform `cloud/platform/main.tf` |
| `bh-trackit-dev` | Postgres gestionado (DBaaS) | Terraform `cloud/platform/main.tf` |
| Variables `APP_VERSION`, `SUPABASE_URL`, `SUPABASE_KEY` | Configuración de Vercel | Terraform (`SUPABASE_KEY` como `sensitive`) |

### Flujo de una petición de TrackIt

1. El cliente pide `https://<dominio de producción>/api/shipments/BH-1002` por HTTPS.
2. La red de Vercel termina TLS y entrega la petición a la función Python que ejecuta `trackit/app.py` (Flask).
3. La app llama a la API REST de Supabase (`https://<ref>.supabase.co/rest/v1/...`) con la clave **anon**, leída de `SUPABASE_KEY`.
4. Postgres aplica la política RLS: `anon` solo puede leer; un INSERT anónimo se rechaza (`lab06/evidence/db-04-insert-refused.txt`).
5. La app devuelve el envío en JSON, o 404 si no existe (`BH-0000`, `db-07-api-404.txt`).

`/health` responde la versión de `APP_VERSION` sin tocar la base de datos.

### Automatización, monitoreo y logs (Lab 07)

```
                       Anfitrión 10.10.20.1 (PuTTY, navegador)
                          |  22        |  3000 (Grafana)   |  9090 (Prometheus)
                          v            v                   v
  +-------------------------------- WEB01 10.10.20.20 -------------------------------+
  | Ansible (~/ansible) --SSH 22 / local-->  web01, web02                             |
  | Prometheus :9090  --scrape 15s-->  node_exporter :9100 (web01 y web02)           |
  | Grafana :3000  --consulta-->  Prometheus  (dashboard "BlueHarbor servers",       |
  |                                            alerta "CPU usage (%)" > 80 % 2 min)  |
  | rsyslog imtcp :514  -->  /var/log/remote/<host>/<programa>.log                   |
  +-----------------------------------------------------------------------------------+
                          ^ 514/tcp (cola LinkedList)        ^ 9100 (solo desde .20)
                          |                                  |
  +-------------------------------- WEB02 10.10.20.21 -------------------------------+
  | nginx :80   node_exporter :9100   rsyslog omfwd --> 10.10.20.20:514               |
  +-----------------------------------------------------------------------------------+
```

| Puerto | Host | Abierto a | Regla ipfw |
|---|---|---|---|
| 22, 80/tcp | web01, web02 | 10.10.20.0/24 | `500` |
| 514, 3000, 9090/tcp | web01 | 10.10.20.0/24 | `510` (solo se genera para web01) |
| 9100/tcp | web01, web02 | solo 10.10.20.20 | `600` |
| resto | — | bloqueado | `65000 deny` |

Flujo de métricas: node_exporter expone `/metrics` en cada host; Prometheus las recoge cada 15 s; Grafana las consulta y evalúa la regla de alerta cada minuto.

Flujo de logs: los programas de WEB02 escriben en `/var/run/log`; rsyslog las guarda en local y las reenvía por TCP a WEB01, que las separa por host y programa. Si WEB01 no responde, WEB02 las retiene en cola y las entrega al volver.

## Operations

### Acceso SSH a WEB01

Procedimiento para administrar WEB01 desde el portátil.

1. Abrir la sesión guardada **WEB01** de PuTTY: 10.10.20.20, puerto 22, usuario `opsadmin`, clave `opsadmin_WEB01.ppk` (RSA 4096, con passphrase). La sesión **WEB02** es igual con 10.10.20.21.
2. Para tareas de root, `sudo` con la contraseña de opsadmin (`%wheel ALL=(ALL:ALL) ALL` en `/usr/local/etc/sudoers.d/wheel`).
3. Entre servidores: WEB01 entra a WEB02 con su propia clave ed25519 (`~/.ssh/id_ed25519`), que es la que usa Ansible.

> Desde la reconstrucción del 2026-12-10 lo que sigue en esta sección describe las VMs originales: el hardening de sshd todavía no se ha vuelto a aplicar (ver Riesgos).

Reglas activas en `/etc/ssh/sshd_config`: `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin no`, `MaxAuthTries 3`, `AllowGroups wheel`. Se verifican con `sshd -T`, no leyendo ficheros.

Antes de reiniciar sshd: copia de seguridad en `/root/`, `sshd -t` y una sesión abierta que no se cierra hasta comprobar el acceso por clave desde una segunda ventana. Copia de referencia: `/root/sshd_config.bak-20261202`.

Si el acceso por clave falla, no se toca sshd a ciegas: se abre la consola de la VM en VMware, se entra como `opsadmin` por consola y se revisan `/etc/ssh/sshd_config` y los permisos de `~/.ssh/authorized_keys` (modo `600`, propietario `opsadmin`).

### Runbook del health check

Qué hace: `/usr/local/bin/bh-health.sh` se ejecuta cada 5 minutos desde `/etc/cron.d/bh-health` y escribe una línea por ejecución en `/var/log/bh-health.log` con marca de tiempo, host, load, memoria en porcentaje, disco en porcentaje y estado.

Umbrales: `status=WARN` si el disco llega al 80 % o la memoria al 90 %; en ese caso el script deja además una entrada con `logger -t bh-health`, que cae en `/var/log/messages` porque `syslogd_flags="-s"` está en `/etc/rc.conf`.

Comprobación rutinaria:

```sh
tail -n 5 /var/log/bh-health.log
grep WARN /var/log/bh-health.log | tail
grep bh-health /var/log/messages | tail
```

Si no aparecen líneas nuevas: comprobar que cron corre con `pgrep -l cron`, revisar `/etc/cron.d/bh-health` y lanzar el script a mano con `/usr/local/bin/bh-health.sh` seguido de `tail -1 /var/log/bh-health.log`.

Si el estado es WARN por disco: `df -h /` y `du -xh / --max-depth=2 | sort -h | tail`. Si es por memoria: `top -o res` y `vmstat 2`.

Crecimiento del log: una línea cada 5 minutos, 288 líneas al día.

### Hardening aplicado en WEB01

Cortafuegos: `pf` en lugar de UFW. `sysrc pf_enable=YES` y `sysrc pflog_enable=YES`, módulos cargados con `kldload pf` y `kldload pflog`, reglas en `/etc/pf.conf`.

Actualizaciones: `freebsd-update` ejecutado como root y actualización automática programada en `crontab`.

SSH: las directivas efectivas están en `/etc/ssh/sshd_config` (líneas 125-129): `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `MaxAuthTries 3`, `AllowGroups wheel`. El fichero `/etc/ssh/sshd_config.d/10-hardening.conf` **no se carga**, porque `sshd_config` no tiene `Include`. Tampoco hay que incluirlo: su `AllowGroups sudo` dejaría fuera a `opsadmin`, que está en `wheel`. Comprobación: `sshd -T | grep -iE "passwordauthentication|permitrootlogin|allowgroups"`.

Sistema: `umask 027` en `/etc/login.conf` (`AUTH-9328`) y `/home/opsadmin` en modo 750 (`HOME-9304`).

Índice de hardening de Lynis: 60 antes, 66 después.

### Usuarios y permisos

`opsadmin` (uid 1001, grupos `opsadmin wheel`, shell `/bin/tcsh`), acceso por clave ed25519. `/srv/trackit` con grupo `webteam` y SGID 2775.

### Respuesta a incidentes (Lab 05)

**Quién avisa a quién**

1. Quien detecta la alerta (Suricata, fail2ban o `pflog`) avisa al administrador de sistemas, que en el laboratorio es Felipe Lobos (`opsadmin`).
2. Si hay un acceso con éxito sospechoso o el incidente afecta a DC01, se escala al responsable de seguridad y se aísla el host.

**Qué recoger en WEB01 (como root, en `sh`)**

```sh
date -u
grep "^$(date +%m/%d/%Y)" /var/log/suricata/fast.log
fail2ban-client status sshd
grep -E "Found|Ban|Unban" /var/log/fail2ban.log | tail -20
grep sshd /var/log/auth.log | tail -40
tcpdump -n -e -ttt -r /var/log/pflog | tail -50
pfctl -a "f2b/sshd" -t f2b-sshd -T show
```

Todo se guarda en un único fichero fechado (`/root/incident-AAAAMMDD.txt`). Los logs están en hora CET; se convierten a UTC con la referencia de `date -u`.

**Pasos**

1. **Detección:** anotar la hora UTC de la primera alerta y el control que la generó.
2. **Contención:** confirmar el ban de fail2ban o bloquear el origen a mano en PF.
3. **Evidencias:** ejecutar el bloque anterior **antes** de levantar ningún bloqueo.
4. **Erradicación:** buscar `Accepted` desde el origen en `auth.log` y revisar cuentas y procesos.
5. **Recuperación:** `fail2ban-client set sshd unbanip <IP>` y comprobar que la tabla `f2b-sshd` queda vacía.
6. **Informe:** línea de tiempo en UTC, impacto, lecciones y acciones con responsable, siguiendo el modelo de `lab05/incident-report.md`.

**Nota de shell:** la shell de root es `tcsh`. Antes de pegar bloques con `for`, `2>&1`, `2>/dev/null` o `[...]`, ejecutar `sh`.

### Desplegar TrackIt (Lab 06)

- **Producción:** commit y `git push` a `main`. Vercel construye y publica solo. Comprobar con `curl -s https://<dominio>/health`.
- **Preview:** push a cualquier otra rama (ejemplo: `preview-heading`). Vercel da una URL propia; producción no cambia.
- **Volver atrás:** en Vercel → Deployments, *Promote to Production* sobre el despliegue anterior, o `git revert` y push.

### Cambiar un ajuste (Lab 06)

Los ajustes de Vercel y Supabase se cambian en Terraform, no en el panel web.

1. Desde Git Bash: `gh codespace ssh`, luego `cd /workspaces/blueharbor-infra/cloud/platform && git pull`.
2. Exportar las variables de sesión (`TF_VAR_supabase_org`, `TF_VAR_db_password` desde `~/bh-db-password`, `TF_VAR_supabase_key`). Ver `lab06/iac.md`.
3. Editar `main.tf` (ejemplo: el valor de `APP_VERSION`).
4. `terraform plan -input=false $V` y revisar que solo cambia lo esperado.
5. `terraform apply -input=false $V`.
6. Las variables de entorno de Vercel solo llegan a los **despliegues nuevos**: hacer un redeploy (o un push) y comprobar `/health`.
7. Commit de `main.tf` (nunca de `terraform.tfstate`, `*.tfvars` ni la contraseña), y `gh codespace stop` al terminar.

### Desplegar un cambio con Ansible (Lab 07)

Todo se hace en WEB01, en `~/ansible`, como opsadmin. `-K` pide la contraseña de sudo.

| Qué | Comando |
|---|---|
| Configuración web (nginx, node_exporter, ipfw) | `ansible-playbook web.yml -K` |
| Ensayo sin cambios | `ansible-playbook web.yml -K --check --diff` |
| Nueva versión, servidor a servidor, parando al primer fallo | `ansible-playbook rolling.yml -K -e trackit_version=1.2.0` |
| Prometheus y Grafana | `ansible-playbook monitoring.yml -K` |
| rsyslog | `ansible-playbook logging.yml -K` |
| Comprobar que todo responde | `ansible all -m ping` |

Reglas:

1. Se edita la plantilla o el playbook, nunca el fichero en el servidor. Las cabeceras dicen `Managed by Ansible`: un cambio a mano se pierde en la siguiente ejecución.
2. Primero `--check --diff`, después la ejecución real y luego una segunda ejecución, que debe dar `changed=0`.
3. Las plantillas de ipfw, Prometheus y rsyslog llevan `validate`: si tienen un error, Ansible no las instala.
4. Al terminar, copiar `~/ansible` al repo (`ansible/`) y hacer commit.

### Leer el dashboard (Lab 07)

- Grafana: `http://10.10.20.20:3000`, usuario `admin` (contraseña fuera del repo). Dashboard **BlueHarbor servers**, panel **CPU usage (%)**: una línea por servidor, en porcentaje de CPU ocupada.
- Las líneas verticales punteadas del panel son los cambios de estado de la alerta: amarilla = *Pending* (supera el 80 %), roja = *Firing* (lleva 2 min por encima), verde/azul = vuelta a *Normal*.
- Alerting → Alert rules → **CPU usage (%)** (carpeta `BlueHarbor`, grupo `cpu`): pestaña *Instances* para el estado actual de cada servidor e *History* para las transiciones.
- Si un servidor desaparece del panel: `http://10.10.20.20:9090/targets`. Un target en DOWN es que node_exporter está parado (`ansible-playbook web.yml -K` lo vuelve a arrancar) o que ipfw bloquea el 9100.

### Dónde están los logs (Lab 07)

| Qué | Dónde |
|---|---|
| Logs de WEB02, centralizados | WEB01: `/var/log/remote/web02.blueharbor.internal/<programa>.log` |
| Logs locales de cada host | `/var/log/messages`, `/var/log/auth.log` (SSH y sudo), `/var/log/security`, `/var/log/cron` |
| Búsquedas preparadas | `lab07/logging.md`: SSH fallido, avisos de bh-health y uso de sudo |

Los ficheros son de root: `sudo grep …` o `sudo tail -f …`. FreeBSD no tiene `journalctl`.

## Risks

### Hallazgos de Lynis no corregidos (Lab 03)

Segunda auditoría: índice de hardening 60 a 66. De las 26 sugerencias, se aplicaron `AUTH-9328` y `HOME-9304`. Las 24 restantes quedan abiertas con este motivo.

| ID | Hallazgo | Decisión | Motivo |
|---|---|---|---|
| AUTH-9218 | Cuenta con shell `/usr/local/libexec/uucp/uucico` inexistente | No corregido | Cuenta del sistema base; la shell no existe, así que no hay login posible. Deshabilitarla no reduce superficie remota y puede afectar a `freebsd-update`. |
| FILE-6310 | `/home` en partición separada | No corregido | WEB01 ya está instalada con UFS+GPT (`ada0p2` / 24G) y el snapshot `base-hardened` está tomado; reparticionar exige reinstalar. Mitigación: el health check avisa al 80 % de `/`. |
| FILE-6310 | `/tmp` en partición separada | No corregido | Igual que `/home`: `/tmp` vive en `ada0p2`. Se valora al reconstruir la VM en el Lab 04. |
| FILE-6310 | `/var` en partición separada | No corregido | Igual que `/home`: `/var` vive en `ada0p2`. |
| NAME-4028 | Comprobar la configuración DNS del dominio | No corregido | El dominio `blueharbor.internal` lo sirve DC01 en 10.10.20.10 y el search domain está configurado; Lynis no puede validarlo desde el host. Falso positivo en este entorno. |
| NAME-4404 | Añadir IP y FQDN a `/etc/hosts` | No corregido | Duplicaría la fuente de verdad: el registro A `web01` ya existe en la zona de DC01. Añadirlo enmascararía un fallo de DNS en las pruebas. |
| HTTP-6710 | HTTPS en los virtual hosts de nginx | No corregido | Requiere certificado y nombre válido; el lab no tiene CA. Se aborda cuando TrackIt se publique (Lab 06 y 07). |
| SSH-7408 | `AllowTcpForwarding`, `ClientAliveCountMax`, `LogLevel`, `MaxSessions`, `Port`, `TCPKeepAlive`, `UseDNS`, `AllowAgentForwarding` | No corregido | Criterio del Exercise 3.4: no tocar SSH en la misma sesión. El acceso ya está restringido a clave ed25519, sin password, sin root, `MaxAuthTries 3` y `AllowGroups sudo`. Cambiar `Port` rompería la regla `ssh-web01` (2220 a 22). Se revisan en el Lab 05. |
| LOGG-2154 | Logging a un host externo | No corregido | No existe colector todavía; el envío centralizado es el Exercise 7.5 con rsyslog en WEB01. |
| ACCT-2754 | Process accounting | No corregido | Escribe de forma continua en disco y el objetivo del lab es mantener `/` por debajo del 80 %; el workbook no pide auditoría de procesos. |
| TIME-3104 | NTP | No corregido | El desfase de una hora se corrigió a mano y la zona quedó en Europe/Paris. Habilitar ntpd requiere salida UDP/123 estable desde la NAT Network, que no está garantizada. |
| TOOL-5002 | Herramientas de automatización | No corregido | Falso positivo: Ansible se instala en el Lab 07. |
| FILE-7524 | Restringir permisos de ficheros | No corregido | El informe no da la lista concreta; aplicar `chmod` a ciegas sobre el sistema base puede romper servicios. La parte de homes se corrigió con `HOME-9304`. |
| HOME-9306 | Propiedad de los directorios personales | No corregido | Revisado a mano: `/home/opsadmin` es `opsadmin:opsadmin` y no hay otros homes. Sin hallazgo real. |
| KRNL-6000 | Valores sysctl distintos del perfil de Lynis | No corregido | Los valores de `/etc/sysctl.conf` son el baseline del lab; el perfil de Lynis propone claves que no aplican a FreeBSD 15.1 o que interfieren con pf. |
| HRDN-7222 | Restringir compiladores a root | No corregido | El sistema base incluye `cc` y restringirlo afecta a cualquier compilación futura; no hay puertos instalados que lo justifiquen. Se valora en el Lab 05. |
| HRDN-7230 | Instalar un escáner de malware | No corregido | Añade software no previsto en el workbook; la detección del lab se cubre con Suricata y fail2ban en el Lab 05. |

### Registro de riesgos y exposición (Lab 05)

- **Registro de riesgos:** [`lab05/risk-register.md`](../lab05/risk-register.md). Los dos riesgos más altos (12/16) son el password spraying contra DC01 y el ransomware sobre el recurso de Finance.
- **Tabla de exposición:** [`lab05/exposure.md`](../lab05/exposure.md). WEB01 expone solo 22/tcp. DC01 tiene 20 puertos alcanzables; de los cuatro sin justificar, 139, 593 y 5985 siguen abiertos y 5357 ya está bloqueado.

### Riesgos abiertos tras el Lab 05

| Riesgo | Host | Severidad | Origen | Acción |
|---|---|---|---|---|
| WinRM (5985/tcp) expuesto a toda la VLAN 20 | DC01 | Alta | `lab05/exposure.md` §11 | Filtrar por origen (solo Admins) |
| SSH con `PasswordAuthentication yes` y `PermitRootLogin yes` (ver nota) | WEB01, WEB02 | Alta | Simulacro 5.5 | **Cerrado en ambos hosts el 2026-12-02** |
| SYN scan no detectado por Suricata | WEB01 | Media | `lab05/incident-report.md` §10 | A1, A2 |
| Conexiones SSH preauth no atribuibles por fail2ban | WEB01 | Media | `lab05/incident-report.md` §10 | A3 |
| `UseDNS yes` y `LoginGraceTime 120` en sshd | WEB01 | Baja | `lab05/incident-report.md` §10 | A4, A5 (cierra parte de SSH-7408) |
| SERVERS → USERS/ADMIN sin filtro | Red | Media | `lab05/segmentation.md` | Ampliar ACL en R-HQ |
| Consola de los switches sin contraseña | Switches | Media | `lab05/segmentation.md` | `line con 0` con `login local` |

**Nota sobre el hardening SSH.** En el simulacro del 5.5, WEB01 pidió contraseña a usuarios inexistentes. La verificación posterior lo confirmó:

- `/etc/ssh/sshd_config` no tiene `Include`, así que `10-hardening.conf` nunca se cargó desde el Lab 03.
- Las líneas 125-126 del fichero principal tenían `PermitRootLogin yes` y `PasswordAuthentication yes`.
- Con `AllowGroups wheel`, root podía autenticarse por contraseña desde toda la VLAN 20.

Corrección del 2026-12-02:

```sh
cp /etc/ssh/sshd_config /root/sshd_config.bak-20261202
sed -i '' -E 's/^[#[:space:]]*PasswordAuthentication .*/PasswordAuthentication no/; s/^[#[:space:]]*PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config
sshd -t && service sshd restart
```

Verificación en ambos hosts: `sshd -T` devuelve `permitrootlogin no`, `passwordauthentication no`, `maxauthtries 3` y `allowgroups wheel`. La prueba cruzada `ssh -o PreferredAuthentications=password opsadmin@<otro host>` responde `Permission denied (publickey)` sin pedir contraseña, tanto de WEB02 a WEB01 como de WEB01 a WEB02.

WEB02 heredó el mismo fallo al clonarse. Antes de corregirlo se comprobó que tenía la misma clave autorizada (`SHA256:Ea886jkVImhvrhMCCKMQn1ticUg9zwGrgcYZ8DSMlyI opsadmin@WEB01`, RSA 4096) con permisos `600` y `.ssh` en `700`, porque hasta ese momento se accedía a WEB02 con contraseña. Desde el 2026-12-02 se accede a WEB02 con `web01.ppk`, igual que a WEB01.

Lección: el índice de Lynis (60 → 66) y la documentación del Lab 03 daban por aplicado un control que no lo estaba. La configuración se verifica con `sshd -T`, no leyendo ficheros.

### Riesgos cloud (Lab 06)

| Riesgo | Impacto | Control |
|---|---|---|
| Cuota de Codespaces agotada (GitHub Free: 120 núcleo-hora y 15 GB-mes) | Sin entorno de Terraform hasta el mes siguiente | Límite de gasto en US$0, parada a los 30 min de inactividad, `gh codespace stop` al final de cada sesión. Uso de diciembre: ≈ US$0.56 bruto, US$0 facturado (`lab06/usage.md`) |
| Pausa del proyecto Supabase Free tras una semana sin actividad | La API de TrackIt falla en la consulta de envíos; `/health` sigue respondiendo | Reanudar desde el panel de Supabase. Para producción, plan Pro (`lab06/usage.md`) |
| Vercel Hobby es de uso no comercial | No se puede usar para clientes reales | Pasar a Pro antes de cualquier uso con clientes |
| Fuga de tokens (Vercel, Supabase) | Control total de los proyectos con los permisos del token | Solo en secrets de Codespaces, limitados al repo; permisos mínimos; caducidad de 30 días; revocar al cerrar el lab. Un token se vio en pantalla durante el lab y se eliminó |
| Fuga de la clave `service_role` | Salta el RLS, lectura y escritura total | TrackIt usa solo la clave `anon`; `service_role` no está en Vercel ni en Git (comprobado con `git grep`) |
| Estado de Terraform solo dentro del Codespace | Si se borra el Codespace, se pierde el state y Terraform deja de conocer los recursos | No borrar el Codespace hasta la C.4; si ocurre, `terraform import` (procedimiento en `lab06/iac.md` y `paas.md`). Backend remoto como mejora |

### Riesgos tras la reconstrucción y el Lab 07

| Riesgo | Impacto | Acción |
|---|---|---|
| **Los controles del Lab 05 no existen en las VMs nuevas**: sshd acepta contraseña (`keyboard-interactive`, comprobado con `ssh intruso@10.10.20.21`), sin fail2ban, sin Suricata | Fuerza bruta por SSH desde la VLAN sin detección ni bloqueo | Volver a aplicar el hardening de sshd (`PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin no`, `MaxAuthTries 3`) con un playbook, y reinstalar fail2ban sobre ipfw. Hasta entonces, riesgo **abierto** |
| La alerta de CPU no avisa a nadie (contact point vacío) | Un *Firing* solo se ve si alguien mira Grafana | Configurar un contact point (correo o webhook) |
| 514/tcp sin cifrar ni autenticar, abierto a toda la VLAN | Cualquier host de 10.10.20.0/24 puede inyectar logs falsos en el colector | Limitar la regla `510` a .21 o usar TLS en rsyslog |
| Cola de logs en memoria en WEB02 | Si WEB02 se reinicia con el colector caído, se pierden los mensajes pendientes | `queue.filename` y `queue.saveOnShutdown` |
| Todo el monitoreo y los logs en WEB01 | Si cae WEB01 se pierden métricas, alertas e histórico de logs | Aceptado en el lab; en producción, un host de monitoreo aparte |
| Rolling update despliega antes de comprobar | Un host que falla queda con la versión nueva sin verificar (`lab07/orchestration.md`) | `pre_tasks` de comprobación y `block`/`rescue` con vuelta atrás |
| El proyecto de Ansible vive en WEB01 | Si se pierde WEB01 antes del commit, se pierde la automatización | Copiarlo a `ansible/` en el repo al terminar cada sesión |
