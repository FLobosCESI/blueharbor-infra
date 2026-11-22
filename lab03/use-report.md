# Lab 03 — WEB01: USE y hardening

## Ejercicio 3.3 · Diagnóstico de rendimiento (método USE)

**Objetivo:** medir el comportamiento normal, generar carga y determinar qué recurso se satura primero.

### Procedimiento realizado

Se registraron medidas de referencia con `vmstat`, `mpstat`, `iostat` y `free`. Después se generó carga de CPU, memoria y disco con `stress-ng`, observando las métricas correspondientes.

### Resultados observados

Completar con los valores medidos en WEB01; no se incluyen cifras que no aparecen en la evidencia disponible.

| Recurso | Utilización (valor, herramienta) | Saturación (valor, herramienta) | Errores (dónde se revisó) |
|---|---|---|---|
| CPU | Pendiente de registrar | Pendiente de registrar | Pendiente de registrar |
| Memoria | Pendiente de registrar | Pendiente de registrar | Pendiente de registrar |
| Disco | Pendiente de registrar | Pendiente de registrar | Pendiente de registrar |
| Red | Pendiente de registrar | Pendiente de registrar | Pendiente de registrar |

### Conclusión USE

Pendiente de completar con los resultados medidos: indicar qué recurso se saturó primero y qué cambio se recomienda.

## Ejercicio 3.4 · Hardening de WEB01

**Entorno:** FreeBSD 15.1 en VMware Workstation Pro; host WEB01, `10.10.20.20`, dominio `blueharbor.internal`; Lynis 3.1.7.

### Línea base y resultado

| Medición | Antes | Después |
|---|---:|---:|
| Lynis hardening index | 68 | 74 |
| Sugerencias | 15 | 12 |
| Accounting information (ACCT-2754) | NOT FOUND | OK |
| Permissions of home directories | WARNING | OK |
| `net.inet.icmp.drop_redirect` | DIFFERENT | OK |
| `net.inet.ip.redirect` | DIFFERENT | OK |
| `net.inet.tcp.blackhole` | DIFFERENT | OK |
| `net.inet.tcp.drop_synfin` | DIFFERENT | OK |
| `net.inet.udp.blackhole` | DIFFERENT | OK |
| PKGS-7381 | Base de auditoría no disponible | 3 paquetes vulnerables detectados |

### Cambios aplicados y verificaciones

| Área | Cambio o verificación | Resultado registrado |
|---|---|---|
| Firewall PF | Reglas cargadas y validadas con `pfctl -nf` y `pfctl -f`; tráfico entrante SSH/HTTP e ICMP permitido desde `10.10.20.0/24`; salida permitida | Configuración validada; contadores inicialmente en cero |
| Registro PF | `pflog` habilitado y servicio iniciado | `/var/log/pflog` disponible; pendiente generar y leer tráfico para evidencia |
| Sysctl | Ajustes de red y privacidad registrados en `/etc/sysctl.conf` | Lynis confirmó como OK los cinco parámetros enumerados arriba |
| Hosts | `10.10.20.20 WEB01.blueharbor.internal WEB01` en `/etc/hosts` | `getent hosts WEB01.blueharbor.internal` devolvió `10.10.20.20` |
| Umask | `umask=027` en la clase `default`; base regenerada con `cap_mkdb /etc/login.conf` | En sesión de `opsadmin`, `umask` mostró `27` (equivale a `0027`) |
| Cuenta `toor` | Bloqueada con `pw lock toor` | `/etc/master.passwd` mostró `*LOCKED*` |
| Directorio de usuario | `chmod 750 /home/opsadmin` | `ls -ld` mostró `drwxr-x---` |
| Auditoría de paquetes | `pkg audit -F` | 4 avisos en 3 paquetes; detalles abajo |
| Accounting | `accounting_enable=YES`; servicio iniciado | `/var/account/acct` presente y actividad visible con `lastcomm` |
| Actualizaciones | `/etc/cron.d/freebsd-update` creado con comprobaciones programadas de FreeBSD Update y paquetes | Propietario `root:wheel`, modo `644`; cron reiniciado |
| Puertos | `sockstat -4 -6 -l` | `sshd` en 22/tcp y `ntpd` en 123/udp, según la salida revisada |
| Modo promiscuo | `ifconfig -a | grep -i promisc` | Solo apareció `pf0`, identificado en el laboratorio como interfaz de `pflog`; `em0` y `lo0` no mostraron `PROMISC` |
| DNS | Durante la prueba se comentó temporalmente `10.10.20.10`; después se restauró `/etc/resolv.conf` | La demora coincidía con el primer DNS apagado; con DC01 encendida se mantiene la configuración de ambos DNS |

### Hallazgos de paquetes

La salida de `pkg audit -F` mostró cuatro avisos en tres paquetes: `python312-3.12.16` (CVE-2025-15367 y CVE-2025-15366), `dbus-1.16.2_4,1` (CVE-2026-120749) y `py312-setuptools-63.1.0.3` (CVE-2025-47273). Se registraron como desviaciones pendientes; no consta que se hayan remediado.

### Puertos en escucha

| Puerto | Protocolo | Proceso | Justificación registrada |
|---|---|---|---|
| 22 | TCP IPv4/IPv6 | `sshd` | Administración remota; PF limita el acceso entrante a `10.10.20.0/24` |
| 123 | UDP IPv4/IPv6 | `ntpd` | Sincronización de hora; escucha documentada como desviación |
| — | — | `pf0` | Interfaz de logging de PF; falso positivo de la búsqueda de `PROMISC` |

### Desviaciones y notas

- **PKGS-7381:** paquetes vulnerables indicados arriba; no consta remediación en este laboratorio.
- **NTP:** Lynis cambió `unreliable ntp peers` de `NONE` a `FOUND`; se debe documentar como hallazgo pendiente de análisis, no atribuir causalidad sin más evidencia.
- **NETW-3014:** `pf0` apareció en la búsqueda de `PROMISC`; se trató como falso positivo según la revisión del laboratorio. `em0` y `lo0` no mostraron la bandera.
- **Accounting:** la prueba de `umask` se verificó de forma interactiva con una sesión nueva de `opsadmin`; `tcsh` presentó `27`, equivalente a `0027`.
- **USE:** faltan las medidas numéricas del ejercicio 3.3 y la conclusión basada en ellas.

### Evidencias y artefactos

- Auditoría antes: `/tmp/lynis-before.txt` y `/tmp/lynis-before.log`.
- Auditoría después: `/tmp/lynis-after.txt`.
- Comparación: `diff` entre los informes antes y después.
- Configuraciones revisadas: `/etc/pf.conf`, `/etc/sysctl.conf`, `/etc/hosts`, `/etc/login.conf`, `/etc/master.passwd`, `/etc/cron.d/freebsd-update`.
- Snapshot VMware: `base-hardened`, verificada mediante `vmrun listSnapshots`.
- Informe de hardening versionado en `lab03/hardening.md`; commit `5a4bb7b`.

## Conclusión

El índice de hardening de Lynis aumentó de 68 a 74 y las sugerencias bajaron de 15 a 12. Se verificaron los cambios de configuración, cuentas, permisos y accounting indicados. Permanecen documentados los avisos de paquetes y el hallazgo NTP; además, se deben completar las mediciones del ejercicio USE con los valores observados en WEB01.
