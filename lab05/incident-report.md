# BlueHarbor — Lab 05 · Informe de incidente (Ejercicio 5.5)

**Caso:** BlueHarbor — CESI International, 2026 Cloud Computing & DevOps
**Autor:** Felipe Lobos
**Fecha del simulacro:** 2026-12-02, 22:15–22:23 UTC
**Tipo:** simulacro controlado (WEB02 actúa como atacante)
**Activo afectado:** WEB01 (10.10.20.20)
**Origen del ataque:** WEB02 (10.10.20.21)
**Severidad:** baja, sin compromiso

---

## 1. Resumen

Entre las 22:15 y las 22:23 UTC, WEB02 ejecutó contra WEB01 tres acciones ofensivas:

1. Un escaneo de puertos TCP SYN.
2. Una respuesta HTTP con la firma `uid=0(root)`.
3. Una serie de intentos SSH con usuarios inexistentes.

Cada control respondió de forma distinta:

- **Suricata** detectó la firma HTTP de forma inmediata, pero **no generó alerta** para el escaneo.
- **PF** registró el escaneo en `pflog`: 2 008 paquetes de WEB02 bloqueados.
- **fail2ban** baneó a WEB02 a las 22:22:31 UTC, después de 4 fallos atribuibles. Cinco conexiones SSH previas quedaron fuera de su recuento porque sshd las registró sin IP de origen.

No hubo autenticación con éxito desde WEB02 ni cambios en WEB01.

---

## 2. Convenciones de tiempo

Los logs de WEB01 (`fast.log`, `auth.log`, `fail2ban.log`) están en hora local CET (UTC+1). La correspondencia
se verificó con `date -u` en ambas máquinas: `date -u` = 22:15:12 UTC mientras `fast.log` registraba 23:xx CET.
Todas las horas de este informe están en **UTC**; la hora original del log se indica entre paréntesis cuando
difiere.

---

## 3. Evidencias

| ID | Fuente | Host | Comando |
|---|---|---|---|
| E1 | Salida de nmap y marcas `date -u` | WEB02 | `date -u ; nmap -sS -T4 10.10.20.20 ; date -u` |
| E2 | `/var/log/pflog` | WEB01 | `tcpdump -n -e -ttt -r /var/log/pflog \| grep 10.10.20.21` |
| E3 | `/var/log/suricata/fast.log` | WEB01 | `grep "^12/02/2026" /var/log/suricata/fast.log` |
| E4 | `/var/log/auth.log` | WEB01 | `grep sshd /var/log/auth.log \| tail -30` |
| E5 | `/var/log/fail2ban.log` | WEB01 | `grep -E "Found\|Ban" /var/log/fail2ban.log` |
| E6 | Estado de fail2ban | WEB01 | `fail2ban-client status sshd` |
| E7 | Tabla PF de fail2ban | WEB01 | `pfctl -a "f2b/sshd" -t f2b-sshd -T show` |
| E8 | Configuración efectiva de sshd | WEB01 | `sshd -T \| grep -iE "persourcepenal\|maxstartups\|logingracetime\|usedns"` |

Las evidencias E2 a E8 se consolidaron en `/root/incident-5.5.txt` en WEB01. E1 y las salidas de WEB02 se
conservan como capturas de la sesión PuTTY.

---

## 4. Línea de tiempo

| # | Hora UTC | Origen | Evento | Evidencia |
|---|---|---|---|---|
| 1 | 22:15:12 | WEB01 | Inicio de la monitorización en vivo de `fast.log` (`tail -f`) | Terminal WEB01 |
| 2 | 22:15:23 | WEB02 | Inicio de `nmap -sS -T4 10.10.20.20` | E1 |
| 3 | 22:15:23–22:15:28 | WEB02 → WEB01 | Escaneo completado en 5,14 s: 22/tcp open, 80/tcp closed, 998 filtered | E1 |
| 4 | 22:15:23–22:15:28 | WEB01 | PF bloquea y registra los SYN del escaneo con la regla 0 (`block drop in log all`), p. ej. puertos 9593, 2042, 1503, 49153; 2 008 entradas de WEB02 en `pflog`. El SYN al 80 pasa por la regla 2 | E2 |
| 5 | 22:15:23–22:15:28 | WEB01 | Suricata **no genera ninguna alerta** durante el escaneo | E3 (sin entradas entre 23:14:03 y 23:16:12 CET) |
| 6 | 22:15:37 | WEB02 | WEB02 sirve en el puerto 80 una respuesta HTTP con `uid=0(root) gid=0(wheel)` (`nc -N -l 80`) | E1 |
| 7 | 22:16:12 (23:16:12 CET) | WEB01 | Suricata alerta: sid 2100498 *GPL ATTACK_RESPONSE id check returned root* y sid 2221010 *HTTP unable to match response to request*, flujo 10.10.20.21:80 → 10.10.20.20:49196 | E3 |
| 8 | 22:17:22 | WEB02 | Inicio de 6 intentos SSH (`wronguser1` a `wronguser6`, `ConnectTimeout=3`) | E1 |
| 9 | 22:17:27–22:17:39 (CET +1) | WEB01 | Cinco sesiones terminan antes del intercambio de saludo: `Connection from UNKNOWN port -1: Broken pipe [preauth]`. PF registra los SYN como `pass` al puerto 22 | E4, E2 |
| 10 | 22:17:37 | WEB01 | `Invalid user wronguser6 from 10.10.20.21 port 25027`. fail2ban: fallo 1 | E4, E5 |
| 11 | 22:18:45 | WEB01 | `Failed password for invalid user wronguser6`. fail2ban: fallo 2 | E4, E5 |
| 12 | 22:19:53 | WEB02 | Segunda serie de intentos SSH sin `ConnectTimeout` | E1 |
| 13 | 22:20:03 | WEB01 | `Invalid user wronguser1 from 10.10.20.21 port 45001`. fail2ban: fallo 3 | E4, E5 |
| 14 | 22:22:00 | WEB01 | `Timeout before authentication for connection from 10.10.20.21` (`LoginGraceTime 120`) | E4, E8 |
| 15 | 22:22:30 | WEB01 | fail2ban: fallo 4, intento con `wronguser2` | E5 |
| 16 | 22:22:31 | WEB01 | **`Ban 10.10.20.21`**; la IP entra en la tabla `f2b-sshd` del ancla PF `f2b/sshd` | E5, E7 |
| 17 | 22:23:18 | WEB01 | Verificación: `Currently banned: 1`, `Total failed: 4`, `Banned IP list: 10.10.20.21` | E6 |

---

## 5. Impacto

- **Confidencialidad:** ninguno. El atacante solo confirmó que el 22/tcp está abierto y que el 80/tcp está
  cerrado, información ya documentada en `exposure.md`.
- **Integridad:** ninguno. No hay `Accepted` desde 10.10.20.21 en `auth.log`; los únicos accesos válidos del
  periodo son de `opsadmin` desde 10.10.20.1 (anfitrión, clave pública).
- **Disponibilidad:** ninguno. sshd siguió aceptando conexiones de 10.10.20.1 durante todo el simulacro.

---

## 6. Detección

| Ataque | Control | ¿Detectado? | Tiempo hasta la detección |
|---|---|---|---|
| Escaneo SYN | Suricata (ET Open) | **No** | — |
| Escaneo SYN | PF + `pflog` | Sí, registrado (no alerta) | Inmediato, pero solo visible si alguien revisa `pflog` |
| Respuesta `uid=0(root)` | Suricata | Sí, alerta prioridad 2 | < 1 s desde el tráfico |
| Fuerza bruta SSH | fail2ban | Sí, ban | 4 min 54 s entre el primer fallo atribuible (22:17:37) y el ban (22:22:31) |
| Conexiones SSH preauth | fail2ban | **No** | Las 5 líneas `UNKNOWN port -1` no llevan IP y no cuentan |

En total WEB02 abrió **11 conexiones SSH** antes de quedar bloqueado: 6 en la primera serie y 5 en la segunda.
Solo 4 eran atribuibles.

---

## 7. Contención

- fail2ban (`maxretry = 4`, `findtime = 10m`, `bantime = 15m`) añadió 10.10.20.21 a la tabla `f2b-sshd` del
  ancla PF `f2b/sshd` a las 22:22:31 UTC.
- El ban expira automáticamente a las 22:37:31 UTC si no se levanta antes.
- No se requirió contención manual adicional: el atacante es un host del laboratorio.

---

## 8. Erradicación

- No hay artefactos maliciosos en WEB01. El único contenido sospechoso (`uid=0(root)`) lo sirvió WEB02, y el
  proceso `nc` terminó al cerrar la conexión (opción `-N`).
- Ninguna cuenta nueva ni autenticación correcta desde 10.10.20.21 (E4).

---

## 9. Recuperación

Ejecutado después de la verificación de las 22:23:18 UTC:

```sh
fail2ban-client set sshd unbanip 10.10.20.21     # devuelve 1
pfctl -a "f2b/sshd" -t f2b-sshd -T show          # vacío
fail2ban-client status sshd                      # Currently banned: 0, Total banned: 1
```

WEB02 vuelve a alcanzar el puerto 22 de WEB01.

### 9.1 Hallazgo posterior: autenticación por contraseña activa en WEB01

WEB01 pidió contraseña a los usuarios inexistentes (`wronguserN@10.10.20.20's password:`), lo que no encajaba con
el hardening documentado en el Lab 03. La verificación con `sshd -T` mostró:

- `passwordauthentication yes` y `permitrootlogin yes` (líneas 125-126 de `/etc/ssh/sshd_config`).
- `allowgroups wheel`, que incluye a root.
- `/etc/ssh/sshd_config` sin `Include`, por lo que `/etc/ssh/sshd_config.d/10-hardening.conf` nunca se aplicó.

Consecuencia: durante todo el periodo, root podía autenticarse por contraseña desde la VLAN 20. El simulacro no
lo explotó (no hay `Accepted` desde 10.10.20.21), pero la exposición era real.

Corrección aplicada el 2026-12-02, con copia previa en `/root/sshd_config.bak-20261202`, `sshd -t` y la sesión
de administración abierta:

- `PasswordAuthentication no` y `PermitRootLogin no`.
- Verificación con `sshd -T`.
- Prueba desde WEB02 con `ssh -o PreferredAuthentications=password opsadmin@10.10.20.20`: responde
  `Permission denied (publickey)` sin pedir contraseña.

WEB02, clon de WEB01, tenía la misma configuración. Se corrigió igual el mismo día, después de comprobar que su
`authorized_keys` contenía la clave de `opsadmin` (huella `SHA256:Ea886jkV…SMlyI`). La verificación inversa desde
WEB01 (`ssh -o PreferredAuthentications=password opsadmin@10.10.20.21`) responde `Permission denied (publickey)`.

---

## 10. Lecciones aprendidas

1. **Suricata no ve un SYN scan simple con ET Open.** El escaneo de 998 puertos en 5 s pasó sin alerta. PF sí
   lo registró, pero `pflog` no genera alertas: la detección dependía de que alguien leyera el log.
2. **Hay conexiones SSH que fail2ban no puede atribuir.** Las sesiones cortadas antes del intercambio de saludo se
   registran como `Connection from UNKNOWN port -1` y no suman al recuento. Un atacante con un timeout corto
   puede abrir conexiones sin acercarse al umbral de baneo.
3. **El saludo inicial de sshd llega tarde.** Cinco clientes con `ConnectTimeout=3` agotaron el tiempo
   antes de recibirlo. La hipótesis principal es `UseDNS yes`, con resolución inversa lenta para 10.10.20.21;
   **no está confirmada**.
4. **`LoginGraceTime 120` es largo.** Una conexión sin credenciales mantuvo un proceso `sshd-session` abierto
   dos minutos (evento 14).
5. **Los logs no están en UTC.** Reconstruir la línea de tiempo obligó a convertir CET a UTC a mano.
6. **El umbral efectivo es más alto que `maxretry`.** Con `maxretry = 4` hicieron falta 11 conexiones y casi
   cinco minutos para bloquear al atacante.
7. **La documentación no es la configuración.** El dossier daba por desactivados el login de root y la
   contraseña en SSH desde el Lab 03, y no lo estaban. Solo el comportamiento observado en el simulacro lo
   reveló. Los controles se verifican con la herramienta que muestra la configuración efectiva (`sshd -T`).

---

## 11. Acciones

| # | Acción | Responsable | Plazo | Lección |
|---|---|---|---|---|
| A1 | Añadir una regla local de umbral para escaneos SYN (p. ej. `threshold: type both, track by_src, count 20, seconds 5` sobre `flags:S`) y comprobarla repitiendo el nmap | Felipe Lobos | Antes del Capstone C.2 | 1 |
| A2 | Enviar `pflog` al sistema centralizado de logs del Lab 07 y alertar sobre ráfagas de `block` por origen | Felipe Lobos | Lab 07 (7.5) | 1 |
| A3 | Poner `mode = aggressive` en el jail `sshd` para contar también los fallos preauth y repetir la prueba con `ConnectTimeout=3` | Felipe Lobos | Antes del Capstone C.2 | 2, 6 |
| A4 | Probar `UseDNS no` en `/etc/ssh/sshd_config`, reiniciar sshd y medir de nuevo el saludo con `ssh -v` | Felipe Lobos | Antes del Capstone C.2 | 3 |
| A5 | Reducir `LoginGraceTime` a 30 s | Felipe Lobos | Antes del Capstone C.2 | 4 |
| A6 | Documentar el desfase CET/UTC en el runbook de respuesta a incidentes o configurar los logs en UTC | Felipe Lobos | Hecho (dossier, Operations) | 5 |
| A7 | Desactivar `PasswordAuthentication` y `PermitRootLogin` en SSH. en WEB01 y WEB02 | Felipe Lobos | Hecho (2026-12-02) | 7 |

---

## 12. Desviaciones respecto al enunciado

Numeración continua con `exposure.md` e `intrusion-detection.md`.

| ID | Enunciado | Entorno real | Tratamiento |
|---|---|---|---|
| D-14 | `journalctl -u ssh` | FreeBSD no usa systemd | `grep sshd /var/log/auth.log` |
| D-15 | `sudo grep UFW /var/log/syslog` | El firewall es PF | `tcpdump -n -e -ttt -r /var/log/pflog` |
| D-16 | Test de Suricata con testmynids.org | La URL ya no sirve la firma (D-08) | Respuesta `uid=0(root)` servida desde WEB02 con `nc -N -l 80` |

---

## 13. Checkpoint del enunciado

| Requisito | Estado |
|---|---|
| Línea de tiempo con al menos seis eventos | 17 eventos (sección 4) |
| Cada evento enlazado a una evidencia | Sí, E1 a E8 |
| Resumen, impacto, detección, contención, erradicación, recuperación, lecciones y acciones con responsable | Secciones 1 y 5 a 11 |

---

*Documento generado para el Ejercicio 5.5 del Lab 05 — caso BlueHarbor.*
