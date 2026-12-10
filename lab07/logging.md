# Lab 07 · 7.5 · Logs centralizados

**Autor:** Felipe Lobos
**Fecha:** 2026-12-10
**Colector:** WEB01 (10.10.20.20), rsyslog 8.2608 con `imtcp` en 514/tcp
**Emisor:** WEB02 (10.10.20.21), rsyslog con `omfwd` por TCP y cola `LinkedList`

## Montaje

Todo se despliega con Ansible (`ansible/logging.yml` y `ansible/templates/rsyslog.conf.j2`). La misma plantilla genera las dos configuraciones:

- **web01** carga `imtcp`, escucha en 514/tcp y escribe lo recibido en `/var/log/remote/%HOSTNAME%/%PROGRAMNAME%.log`.
- **web02** reenvía `*.*` a 10.10.20.20:514 por TCP con `queue.type="LinkedList"` y `action.resumeRetryCount="-1"`, así que guarda los mensajes y reintenta sin límite mientras el colector no responde.
- En los dos hosts rsyslog reemplaza a `syslogd` (`syslogd_enable=NO`, `rsyslogd_enable=YES`), escucha en `/var/run/log` y `/var/run/logpriv` y mantiene los ficheros locales de FreeBSD (`messages`, `security`, `auth.log`, `cron`).
- `validate: rsyslogd -N1 -f %s` comprueba la configuración antes de instalarla.
- ipfw solo abre el 514/tcp en web01 y solo para 10.10.20.0/24 (regla `510`).

## Pruebas

| Prueba | Resultado |
|---|---|
| `ansible web02 -m command -a "logger -t bhtest 'hello from web02'"` | En WEB01 aparece `/var/log/remote/web02.blueharbor.internal/bhtest.log` con `2026-12-10T22:55:25+01:00 web02.blueharbor.internal bhtest[6326] hello from web02` |
| Otros ficheros recibidos de WEB02 sin hacer nada | `sshd-session.log`, `sudo.log`, `devd.log`, `rsyslogd.log`, `ansible-ansible.legacy.command.log` |
| Colector parado 60 s (`sudo service rsyslogd stop`), tres `logger -t bhqueue` desde WEB02, colector arrancado | Los tres mensajes llegan a `bhqueue.log` con la hora en que se generaron (22:56:08, 22:56:10, 22:56:11). Prueba repetida con el mismo resultado (22:57:19, 22:57:22, 22:57:24). **Ningún mensaje perdido** |

## Tres búsquedas útiles

FreeBSD no tiene `journalctl`: las búsquedas locales se hacen con `grep` sobre `/var/log`. Se ejecutan en WEB01 como opsadmin con `sudo`, porque los ficheros son de root.

### 1. Intentos de SSH fallidos en todos los hosts

```sh
sudo grep -hE "sshd.*(Invalid user|Failed|Connection closed by invalid)" \
  /var/log/remote/*/sshd*.log /var/log/auth.log | tail -20
```

Resultado tras `ssh intruso@10.10.20.21` desde el anfitrión y desde WEB01:

```
2026-12-10T23:04:54+01:00 web02.blueharbor.internal sshd-session[6413] Connection closed by invalid user intruso 10.10.20.20 port 20617 [preauth]
2026-12-10T23:05:13+01:00 web02.blueharbor.internal sshd-session[6417] Invalid user intruso from 10.10.20.1 port 1425
2026-12-10T23:05:15+01:00 web02.blueharbor.internal sshd-session[6417] Failed keyboard-interactive/pam for invalid user intruso from 10.10.20.1 port 1425 ssh2
2026-12-10T23:05:16+01:00 web02.blueharbor.internal sshd-session[6417] Connection closed by invalid user intruso 10.10.20.1 port 1425 [preauth]
```

Hay que filtrar por `sshd`: la primera versión de la búsqueda, sin ese filtro, también devolvía la propia línea de `sudo` que registra el comando `grep` en `auth.log`, porque contiene el texto buscado. En FreeBSD 15 el proceso que registra los inicios de sesión es `sshd-session`, no `sshd`; por eso el patrón de fichero es `sshd*.log`.

### 2. Avisos de bh-health

```sh
sudo grep -h "status=WARN" /var/log/remote/*/bh-health.log /var/log/messages | tail -20
```

```
2026-12-10T23:05:25+01:00 web02.blueharbor.internal bh-health[6434] status=WARN disk=85% (test)
```

El script `bh-health.sh` del Lab 03 se perdió con las VMs (D-25). El aviso se generó a mano con `logger -t bh-health` para comprobar la ruta completa (WEB02 → rsyslog → WEB01 → búsqueda). Cuando el health check se vuelva a desplegar, sus avisos caerán en el mismo fichero sin cambiar la búsqueda.

### 3. Uso de sudo

```sh
sudo grep -h "COMMAND=" /var/log/remote/*/sudo.log /var/log/auth.log | tail -20
```

```
2026-12-10T22:57:17.622054+01:00 web01.blueharbor.internal sudo[7948] opsadmin : TTY=pts/1 ; PWD=/home/opsadmin/ansible ; USER=root ; COMMAND=/usr/sbin/service rsyslogd stop
2026-12-10T22:59:09.971418+01:00 web01.blueharbor.internal sudo[8069] opsadmin : TTY=pts/1 ; PWD=/home/opsadmin/ansible ; USER=root ; COMMAND=/bin/cat /var/log/remote/web02.blueharbor.internal/bhqueue.log
```

Cada línea dice quién (`opsadmin`), desde dónde (`TTY`, `PWD`), como quién (`USER=root`) y qué ejecutó (`COMMAND=`). Las acciones de Ansible en WEB02 llegan a `/var/log/remote/web02.blueharbor.internal/sudo.log`.

## Límites

- El 514/tcp va **sin cifrar y sin autenticar**: cualquier host de 10.10.20.0/24 puede escribir en el colector. Mejora: TLS con `gtls` y certificados por host, o limitar la regla `510` de ipfw a las IP de los servidores.
- La cola de WEB02 está **en memoria**: si WEB02 se reinicia mientras el colector está caído, lo pendiente se pierde. Mejora: `queue.filename` y `queue.saveOnShutdown="on"` para que use disco.
- Un solo colector: si se pierde WEB01, se pierde el histórico centralizado.

## Desviaciones

| ID | Workbook | Entorno real |
|---|---|---|
| D-31 | `/etc/rsyslog.d/10-receive.conf` y `90-forward.conf` en Ubuntu, con rsyslog ya instalado | rsyslog instalado con `pkgng` y sustituyendo a `syslogd`; una sola plantilla `rsyslog.conf.j2` con bloques por host |
| D-32 | `/var/log/remote/web02/` | `/var/log/remote/web02.blueharbor.internal/`: rsyslog usa el nombre completo de WEB02 |
| D-33 | `chown syslog:adm /var/log/remote` | No existe el usuario `syslog` en FreeBSD; rsyslog corre como root y crea las carpetas con modo 0750 |
| D-34 | `journalctl` para las búsquedas locales | `grep` sobre `/var/log/auth.log` y `/var/log/messages` |
