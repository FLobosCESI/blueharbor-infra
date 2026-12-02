# BlueHarbor — Lab 05 · Detección y bloqueo de intrusiones (Ejercicio 5.4)

**Caso:** BlueHarbor — CESI International, 2026 Cloud Computing & DevOps
**Autor:** Felipe Lobos
**Fecha:** 2026-11-25 (despliegue) · 2026-12-02 (verificación)
**Alcance:** WEB01 (10.10.20.20) como sensor y host protegido; WEB02 (10.10.20.21) como atacante
**Herramientas:** Suricata 8.0.7, reglas Emerging Threats Open (suricata-update), fail2ban con acción PF, fetch, ping, ssh

---

## 1. Objetivo

Detectar ataques con un IDS (Suricata) y bloquear automáticamente la fuerza bruta SSH (fail2ban) en WEB01.
El enunciado está escrito para Ubuntu 24.04 en VirtualBox; el entorno real es FreeBSD 15.1-RELEASE en
VMware Workstation, por lo que los comandos y rutas se han adaptado (ver sección 6).

---

## 2. Suricata en WEB01

### 2.1 Configuración efectiva

| Elemento | Valor | Comprobación |
|---|---|---|
| Versión | Suricata 8.0.7 RELEASE, modo SYSTEM | Mensaje de arranque en consola |
| Arranque automático | `suricata_enable="YES"` | `sysrc -a` |
| Interfaz | `suricata_interface="em0"` (10.10.20.20), captura pcap | `sysrc -a`, `ifconfig` |
| Fichero de configuración | `/usr/local/etc/suricata/suricata.yaml` | — |
| `HOME_NET` | `"[10.10.20.0/24,172.16.30.0/24]"` (línea 23) | `grep -n HOME_NET` |
| `default-rule-path` | `/var/lib/suricata/rules` (línea 2338) | `grep -n default-rule-path` |
| `rule-files` | `suricata.rules` y `/usr/local/etc/suricata/rules/local.rules` | `grep -n rule-files -A2` |
| Reglas cargadas | 2 ficheros, 53 602 reglas, 0 fallidas, 0 omitidas | `suricata.log`, 2026-12-02 22:57:48 |
| Firmas procesadas | 53 607 (1 259 IP-only, 4 545 payload, 47 566 capa de aplicación, 110 decoder) | `suricata.log` |

Antes de añadir `local.rules` el registro mostraba 1 fichero y 53 601 reglas (2026-11-25 22:44:28); tras
añadirla, 2 ficheros y 53 602 reglas (2026-11-25 23:25:55). La diferencia de una regla es la regla propia.

### 2.2 Firma de prueba (paso 4)

Petición: `fetch -o - http://testmynids.org/uid/index.html` desde WEB01.

```
11/25/2026-23:12:30.387126  [**] [1:2100498:7] GPL ATTACK_RESPONSE id check returned root [**]
[Classification: Potentially Bad Traffic] [Priority: 2] {TCP} 10.10.20.20:56411 -> 172.66.147.243:80
```

Resultado: la firma de prueba del enunciado salta. **Cumplido.**

Al repetir la prueba el 2026-12-02, testmynids.org ya no devuelve la cadena `uid=0(root)`, sino una
página de publicidad (26 kB), y no se genera alerta porque el contenido ya no coincide con la firma (ver D-08).

**Repetición dentro del laboratorio (2026-12-02).** WEB02 sirve la misma respuesta por el puerto 80, el único
puerto TCP no SSH que admite su PF:

```sh
web02# printf 'HTTP/1.0 200 OK\r\n\r\nuid=0(root) gid=0(wheel)\n' | nc -N -l 80
web01# fetch -o - http://10.10.20.21/ ; sleep 3 ; grep "id check" /var/log/suricata/fast.log | tail -2
```

```
12/02/2026-23:13:35.732021  [**] [1:2100498:7] GPL ATTACK_RESPONSE id check returned root [**]
[Classification: Potentially Bad Traffic] [Priority: 2] {TCP} 10.10.20.21:80 -> 10.10.20.20:19384
```

La misma firma salta con tráfico generado entre WEB02 y WEB01, lo que confirma que el sensor funciona sin
depender de un servicio externo. **Cumplido.**

Notas de la repetición:

- El primer intento en el puerto 8080 terminó en `Operation timed out`: el PF de WEB02 (`block drop in log all`)
  solo deja entrar ssh, http e icmp desde 10.10.20.0/24 (ver sección 8 de `exposure.md`).
- Sin la opción `-N`, el `nc` de FreeBSD no cierra la conexión al terminar de enviar y `fetch` queda esperando
  (32 s hasta cortar con Ctrl+C). Con `-N` la transferencia termina en 0 s.

### 2.3 Regla propia (paso 5)

Fichero `/usr/local/etc/suricata/rules/local.rules`:

```
alert icmp any any -> $HOME_NET any (msg:"BH LAB ICMP echo to a server"; itype:8; sid:900001; rev:1;)
```

Prueba: `ping -c 3 10.10.20.20` desde WEB02.

```
12/02/2026-23:06:11.755506  [**] [1:900001:1] BH LAB ICMP echo to a server [**] [Classification: (null)] [Priority: 3] {ICMP} 10.10.20.21:8 -> 10.10.20.20:0
12/02/2026-23:06:12.804859  [**] [1:900001:1] BH LAB ICMP echo to a server [**] [Classification: (null)] [Priority: 3] {ICMP} 10.10.20.21:8 -> 10.10.20.20:0
12/02/2026-23:06:13.835713  [**] [1:900001:1] BH LAB ICMP echo to a server [**] [Classification: (null)] [Priority: 3] {ICMP} 10.10.20.21:8 -> 10.10.20.20:0
```

Tres echo request, tres alertas, origen WEB02. **Cumplido.**

Las alertas anteriores del 2026-11-27 (14:11:47) procedían de `10.10.20.1`, el anfitrión, y no se usan como
evidencia porque el enunciado pide el ping desde WEB02.

`Classification: (null)` es esperado: la regla no lleva `classtype`.

---

## 3. fail2ban en WEB01

### 3.1 Configuración

| Elemento | Valor |
|---|---|
| Arranque automático | `fail2ban_enable="YES"` |
| Jail | `/usr/local/etc/fail2ban/jail.d/sshd.local`, jail `sshd` |
| Parámetros del enunciado | `maxretry = 4`, `findtime = 10m`, `bantime = 15m` |
| Acción de bloqueo | PF (`pf_enable="YES"`, `pflog_enable="YES"`, log en `/var/log/pflog`) |
| `ignoreip` | loopback, `10.10.20.1` (anfitrión) y `10.10.20.2` (gateway NAT), ver D-01 de `exposure.md` |
| Log vigilado | `/var/log/auth.log` (sshd en FreeBSD) |

### 3.2 Prueba de baneo (paso 7)

Cinco intentos `ssh wronguser@10.10.20.20` desde WEB02. Extracto de `/var/log/fail2ban.log`:

```
2026-11-26 01:30:18,466 fail2ban.actions [27799]: NOTICE [sshd] Ban 10.10.20.21
2026-11-26 01:31:49,703 fail2ban.actions [27799]: NOTICE [sshd] Unban 10.10.20.21
```

WEB02 queda bloqueado y se desbloquea manualmente con `fail2ban-client set sshd unbanip 10.10.20.21`
91 segundos después. **Cumplido.**

---

## 4. Checkpoint del enunciado

| Requisito | Estado | Evidencia |
|---|---|---|
| `fast.log` contiene `GPL ATTACK_RESPONSE id check returned root` | Hecho | Alerta 2026-11-25 23:12:30 (testmynids.org) y 2026-12-02 23:13:35 (WEB02 → WEB01), sid 2100498 |
| `fast.log` contiene la regla ICMP propia | Hecho | 3 alertas 2026-12-02 23:06, origen 10.10.20.21 |
| fail2ban banea y desbanea a WEB02 | Hecho | `fail2ban.log` 2026-11-26 01:30:18 / 01:31:49 |

---

## 5. Comandos de verificación (FreeBSD, `sh`)

```sh
sysrc -a | grep -E "suricata|pf|fail2ban|sshd"
grep -nE "HOME_NET:|default-rule-path|rule-files" -A2 /usr/local/etc/suricata/suricata.yaml
grep -E "rules successfully loaded" /var/log/suricata/suricata.log | tail -1
grep -E "id check|BH LAB ICMP" /var/log/suricata/fast.log | tail -8
grep -E "Ban|Unban" /var/log/fail2ban.log | tail -4
fail2ban-client status sshd
```

---

## 6. Desviaciones de entorno

Numeración continua con `exposure.md` (D-01 a D-07).

| ID | Desviación | Impacto | Tratamiento |
|---|---|---|---|
| D-08 | testmynids.org ya no sirve la respuesta de prueba `uid=0(root)` | La firma 2100498 no se puede volver a disparar con esa URL | Se conserva la alerta del 2026-11-25 y se repite el 2026-12-02 sirviendo la misma cadena desde WEB02 con `nc -N -l 80` |
| D-09 | FreeBSD no tiene `af-packet` (exclusivo de Linux) | El paso 2 del enunciado no aplica | Captura pcap sobre `em0` mediante `suricata_interface` en `rc.conf` |
| D-10 | Rutas de FreeBSD: `/usr/local/etc/suricata/` y `/usr/local/etc/fail2ban/` | Distintas de `/etc/...` del enunciado | Documentadas en las secciones 2 y 3 |
| D-11 | `apt`, `systemctl` y `iptables` sustituidos por `pkg`, `service`/`sysrc` y PF | Comandos distintos, mismo resultado | Acción de fail2ban configurada para PF |
| D-12 | Regla propia con `sid:900001` en lugar de `9000001` | Ninguno: el SID no colisiona con las reglas ET cargadas (0 reglas fallidas) | Documentado |
| D-13 | Shell de root `tcsh`: `[...]` y `2>&1` se interpretan distinto | Comandos copiados del enunciado fallan | Verificaciones ejecutadas en `sh` |

---

*Documento generado para el Ejercicio 5.4 del Lab 05 — caso BlueHarbor.*
