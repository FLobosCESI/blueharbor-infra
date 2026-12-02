# BlueHarbor — Lab 05 · Exposición de servicios (Ejercicio 5.3)

**Caso:** BlueHarbor — CESI International, 2026 Cloud Computing & DevOps
**Autor:** Felipe Lobos
**Fecha:** 2026-11-25
**Alcance:** VLAN 20 (10.10.20.0/24) — DC01, WEB01, WEB02
**Herramientas:** nmap 7.991, pfctl, sockstat, sysctl, tcpdump, PowerShell (DC01)

---

## 1. Alcance y método

El ejercicio pide inventariar la superficie expuesta de los tres hosts de la VLAN 20,
justificar cada puerto abierto y corregir al menos una exposición no justificada.

Método aplicado, en este orden:

1. Descubrimiento de hosts con `nmap -sn`.
2. Barrido completo de los 65.535 puertos TCP en cada host con `nmap -p- --min-rate 1000`.
3. Identificación de versiones con `nmap -sV` sobre los puertos abiertos.
4. Contraste con los sockets realmente en escucha: `sockstat -4l` en FreeBSD y
   `Get-NetTCPConnection -State Listen` en Windows.
5. Corrección de una exposición y verificación con `nmap -sS -p <puerto> --reason`.

Los barridos se ejecutaron desde WEB02 (10.10.20.21) cuando el socket raw de nmap
en WEB01 devolvía `Permission denied` (ver Hallazgo 12 y Desviación D-02).

---

## 2. Inventario de hosts

| Host | IP | SO | Interfaz | MAC | Rol |
|---|---|---|---|---|---|
| DC01 | 10.10.20.10 | Windows | — | 00:0C:29:D9:C5:B2 | Controlador de dominio `blueharbor.internal` |
| WEB01 | 10.10.20.20 | FreeBSD 15.1-RELEASE | em0 | — | Servidor web y bastión SSH |
| WEB02 | 10.10.20.21 | FreeBSD 15.1-RELEASE | em0 / em1 | 00:0C:29:9E:C0:72 | Servidor web secundario, em1 en 172.16.30.21 |
| Gateway | 10.10.20.2 | — | — | — | Gateway real de la VLAN 20 |
| Anfitrión | 10.10.20.1 | — | — | — | Adaptador virtual del anfitrión en la red NAT de VMware (origen de la administración) |

`nmap -sn 10.10.20.0/24` devuelve 5 hosts en 3,05 s: `10.10.20.1`, `10.10.20.2`,
`10.10.20.10`, `WEB01.blueharbor.internal` (10.10.20.20) y `10.10.20.21`.

---

## 3. Barridos completos de puertos

| Host | Comando | Abiertos | Cerrados | Filtered | Suma |
|---|---|---|---|---|---|
| DC01 10.10.20.10 | `nmap -p- --min-rate 1000 10.10.20.10` | 21 | 0 | 65.514 | 65.535 |
| WEB01 10.10.20.20 | `nmap -p- --min-rate 1000 10.10.20.20` | 1 | 65.361 | 173 | 65.535 |
| WEB02 10.10.20.21 | `nmap -p- --min-rate 1000 10.10.20.21` | 1 | 0 | 65.534 | 65.535 |

Escaneo con versión de los dos servidores, desde WEB02:

```
nmap -sS -sV -T4 10.10.20.10,20 -oN /root/nmap_sV_dc01_web01.txt
```

Resultado: DC01 con 988 puertos filtered y WEB01 con 999 puertos closed en el rango
por defecto, y `22/tcp open ssh OpenSSH 10.0 (FreeBSD 20250801; protocol 2.0)` en WEB01.

---

## 4. DC01 (10.10.20.10) — 21 puertos alcanzables

| Puerto | Servicio (nmap -sV) | PID | ¿Esperado? | Quién debe llegar | Acción |
|---|---|---|---|---|---|
| 53/tcp | domain (Simple DNS Plus) | 2772 | Sí, DNS del dominio | VLAN 20 | keep |
| 88/tcp | kerberos-sec | 696 | Sí, autenticación AD | VLAN 20 | keep |
| 135/tcp | msrpc | 948 | Sí, RPC de AD | VLAN 20 | keep |
| 139/tcp | netbios-ssn | 4 | No, NetBIOS legado | nadie | filter |
| 389/tcp | ldap (`blueharbor.internal`) | 696 | Sí, directorio | VLAN 20 | keep |
| 445/tcp | microsoft-ds | 4 | Sí, SYSVOL y shares | VLAN 20 | keep |
| 464/tcp | kpasswd5 | 696 | Sí, cambio de contraseña | VLAN 20 | keep |
| 593/tcp | ncadg_http (RPC/HTTP) | 948 | No, RPC sobre HTTP legado | nadie | filter |
| 636/tcp | tcpwrapped (LDAPS) | 696 | Sí, LDAP sobre TLS | VLAN 20 | keep |
| 3268/tcp | ldap (catálogo global) | 696 | Sí, GC | VLAN 20 | keep |
| 3269/tcp | tcpwrapped (GC sobre TLS) | 696 | Sí, GC sobre TLS | VLAN 20 | keep |
| 5357/tcp | wsdapi | 4 | No, WSD/SSDP | nadie | CERRADO (regla Block) |
| 5985/tcp | wsman (WinRM) | 4 | No para este lab | nadie | filter |
| 9389/tcp | mc-nmf (.NET Message Framing / ADWS) | 2696 | Sí, servicios web de AD | VLAN 20 | keep |
| 49664/tcp | msrpc (Microsoft Windows RPC) | 696 | Sí, RPC dinámico | VLAN 20 | keep |
| 49668/tcp | msrpc (Microsoft Windows RPC) | 696 | Sí, RPC dinámico | VLAN 20 | keep |
| 64818/tcp | ncadg http (RPC over HTTP 1.0) | 696 | Sí, RPC dinámico | VLAN 20 | keep |
| 64819/tcp | msrpc (Microsoft Windows RPC) | 2648 | Sí, RPC dinámico | VLAN 20 | keep |
| 64826/tcp | msrpc (Microsoft Windows RPC) | 688 | Sí, RPC dinámico | VLAN 20 | keep |
| 64830/tcp | msrpc (Microsoft Windows RPC) | 2752 | Sí, RPC dinámico | VLAN 20 | keep |
| 64838/tcp | msrpc (Microsoft Windows RPC) | 2752 | Sí, RPC dinámico | VLAN 20 | keep |

Notas de lectura de la tabla:

- Los puertos `648xx` son rangos efímeros de RPC y **cambian entre arranques**; el PID
  asociado también. No deben leerse como un error si en un rescan aparecen otros números.
- `636` y `3269` salen como `tcpwrapped` porque nmap no completa el handshake TLS, no
  porque el puerto esté cerrado.
- Tras aplicar la regla de bloqueo de 5357, la superficie **alcanzable** de DC01 baja de
  21 a 20 puertos, aunque el listener siga vivo en el host.

---

## 5. DC01 — listeners no visibles desde la VLAN

`Get-NetTCPConnection -State Listen` en DC01 muestra cuatro sockets que **no aparecen**
en ningún barrido de nmap desde la VLAN 20:

| Puerto | PID | Visible en nmap | Interpretación |
|---|---|---|---|
| 47001/tcp | 4 | No | WinRM sobre HTTP (System) — descartado por Windows Firewall |
| 49665/tcp | 648 | No | RPC dinámico — descartado por Windows Firewall |
| 49666/tcp | 1236 | No | RPC dinámico — descartado por Windows Firewall |
| 49667/tcp | 1568 | No | RPC dinámico — descartado por Windows Firewall |

Este contraste es la prueba de que el estado `filtered` de DC01 lo produce el firewall
del host y no un servicio caído: el socket existe y escucha, pero el paquete no llega.

---

## 6. WEB01 (10.10.20.20) — exposición

| Puerto | Servicio | PID | ¿Esperado? | Acción |
|---|---|---|---|---|
| 22/tcp | ssh OpenSSH 10.0 (FreeBSD 20250801) | 77405 | Sí, administración | keep |
| 80/tcp | ninguno (sin listener) | — | No aplica | sin servicio |

`sockstat -4l` en WEB01 solo muestra `root sshd 77405 7 tcp4 *:22 *:*`. No hay socket
en 80 ni en loopback, así que la regla `pass in ... port = http` del ruleset permite
tráfico hacia un puerto donde nadie escucha.

---

## 7. WEB02 (10.10.20.21) — exposición

| Puerto | Servicio | PID | ¿Esperado? | Acción |
|---|---|---|---|---|
| 22/tcp | ssh | 70141 | Sí, administración | keep |
| 80/tcp | ninguno (sin listener) | — | No aplica | sin servicio |
| 123/udp | ntpd (4 sockets) | 57159 | Sí, sincronización | keep |

`sockstat -4l` en WEB02 devuelve `root sshd 70141 7 tcp4 *:22 *:*` y cuatro sockets
`udp4` de `ntpd 57159`: `*:123`, `10.10.20.21:123`, `172.16.30.21:123` y `127.0.0.1:123`.

---

## 8. Reglas PF efectivas (idénticas en WEB01 y WEB02)

Salida de `pfctl -sr -a '*'`:

```
block drop in log all
pass in log on em0 inet proto tcp from 10.10.20.0/24 to any port = ssh flags S/SA keep state
pass in log on em0 inet proto tcp from 10.10.20.0/24 to any port = http flags S/SA keep state
pass in log on em0 inet proto icmp from 10.10.20.0/24 to any keep state
pass out all flags S/SA keep state
pass in on em1 inet proto icmp from 172.16.30.0/24 to any keep state
```

`pfctl -sA` devuelve vacío en ambos hosts: no hay anchors, por tanto no hay reglas
ocultas fuera del ruleset principal.

---

## 9. Atribución de los estados `filtered`

Los tres hosts devuelven `filtered` por causas distintas. Distinguirlas es el objetivo
del ejercicio, porque el síntoma en pantalla es el mismo.

| Host | Mecanismo | Evidencia |
|---|---|---|
| DC01 | Windows Firewall descarta el SYN en silencio (sin RST) | 65.514 filtered, 0 closed; 4 listeners invisibles |
| WEB01 | `net.inet.tcp.blackhole=2` suprimía el RST en puertos sin listener | Con `blackhole=0`, el 80 pasa a `closed http reset ttl 64` |
| WEB02 | PF propio (`block drop in log all`) más `blackhole=2` | `pfctl -si`: Blocked 129051 / Passed 4747 |

En WEB02 los dos mecanismos actúan en puertos distintos: en el 80 el SYN **sí** pasa PF
porque la regla 3 lo permite, llega al stack, no hay listener y el RST se suprime por
`blackhole=2`, de modo que sale `filtered`; en cualquier otro puerto, como 5357, el
`block drop in log all` descarta el SYN antes de llegar al stack y también sale `filtered`.

---

## 10. Hallazgos

### Hallazgo 1 — WEB01 expone únicamente SSH

`22/tcp open ssh OpenSSH 10.0 (FreeBSD 20250801; protocol 2.0)`, con 65.361 puertos
cerrados y 173 filtered. Superficie mínima y coherente con un host de administración.

### Hallazgo 2 — El puerto 80 de WEB01 no tiene servicio

`sockstat -4l` solo muestra sshd en `*:22`; el puerto 80 en loopback también está cerrado.
No hay servicio web desplegado en WEB01.

### Hallazgo 3 — El `filtered` del puerto 80 en WEB01 era `blackhole`, no PF

Con `net.inet.tcp.blackhole=2` el SYN llegaba a em0 y se descartaba en silencio, sin RST.
Verificado con `tcpdump` en em0. Tras poner `blackhole=0`, el escaneo pasa a
`80/tcp closed http reset ttl 64` de forma reproducible. **Cerrado.**

### Hallazgo 4 — El ruleset de WEB01 no tiene bloqueos ocultos

`pfctl -sA` vacío y `pfctl -sr -a '*'` con 6 reglas. No existe anchor ni regla de bloqueo
no documentada. **Cerrado.**

### Hallazgo 5 — DC01 expone 21 puertos, cuatro de ellos no justificados

`139/tcp` (NetBIOS legado), `593/tcp` (RPC sobre HTTP legado), `5357/tcp` (WSD/SSDP) y
`5985/tcp` (WinRM) no tienen función necesaria para el dominio en este laboratorio.

### Hallazgo 6 — 5357/tcp (WSD/SSDP) en DC01 — CERRADO

- Antes: `5357/tcp open wsdapi` (`nmap -p- --min-rate 1000 10.10.20.10`).
- Acción: `New-NetFirewallRule -DisplayName "Block WSD 5357" -Direction Inbound -Protocol TCP -LocalPort 5357 -Action Block`.
- Regla: Name `{374c8e8f-ae27-4d27-bd67-f3fcf71c1fcd}`, Enabled True, Direction Inbound,
  Action Block, Profile Any, `PolicyStoreSource PersistentStore`, `PrimaryStatus OK` (65536).
- Filtro de puerto: `Protocol TCP`, `LocalPort 5357`, `RemotePort Any`.
- Listener tras la regla: `0.0.0.0:5357 Listen` (PID 4) — el servicio sigue activo.
- Después: `5357/tcp filtered wsdapi no-response`, con `Host is up, received arp-response`,
  en dos ejecuciones independientes.
- Control de vecindad: `139`, `445`, `593` y `5985` siguen `open syn-ack ttl 128`; solo
  cambia 5357.
- Estado: cerrado. Riesgo residual: la regla es local al host, sin control en VLAN 20.

### Hallazgo 7 — El filtrado de DC01 es del firewall, no de un servicio caído

65.514 puertos filtered y 0 closed, sin RST. La acción Block descarta en silencio, igual
que el perfil de Windows Firewall por defecto.

### Hallazgo 8 — DC01 tiene cuatro listeners que nmap no ve

`47001`, `49665`, `49666` y `49667` están en `Listen` y no aparecen en el barrido. Es la
prueba directa de que el firewall del host filtra antes de que el paquete llegue al socket.

### Hallazgo 9 — WEB02 filtra por PF propio y por `blackhole`

1 puerto abierto y 65.534 filtered. `pfctl -si` muestra `Blocked 129051` frente a
`Passed 4747` en un sentido y `Blocked 1764` frente a `Passed 145353` en el otro: hay
filtrado activo y con volumen.

### Hallazgo 10 — WEB02 tiene una regla `http` muerta

`pass in log on em0 inet proto tcp from 10.10.20.0/24 to any port = http` permite tráfico
hacia un puerto sin listener. No es un riesgo de exposición, pero es configuración
heredada que conviene retirar o documentar.

### Hallazgo 11 — WEB01 y WEB02 comparten ruleset exacto

Las seis reglas son idénticas en ambos hosts. La diferencia de comportamiento entre ellos
no viene de PF, sino del estado del stack (`blackhole`) y del socket raw de nmap.

### Hallazgo 12 — El `EACCES` de `nmap -sS` en WEB01 no es PF

`sendto in send_ip_packet_sd: ... => Permission denied` aparece de forma sistemática
(nmap omite los mensajes tras el décimo). La captura de `pflog0` solo registra
`block in on em0: 10.10.20.10.138 > 10.10.20.255.138: NBT UDP PACKET(138)`, un bloqueo
**entrante** de broadcast NetBIOS procedente de DC01. No hay ninguna línea `block out`, y
`pass out all flags S/SA keep state` está presente. Conclusión: es un artefacto del socket
raw de nmap en WEB01, no del filtro. **Cerrado como desviación de entorno.**

### Hallazgo 13 — `/etc/sysctl.conf` de WEB01 estaba corrupto y duplicado

La línea 16 contenía `net.inet.udp.blackhole=0:` y `sysctl -f` devolvía
`invalid integer '0:' at line 16`, de modo que el valor no se aplicaba al arranque.
Además el archivo tenía entradas duplicadas (`kern.randompid` y el bloque `security.bsd.*`
aparecían dos veces), lo que hacía que `kern.randompid` se aplicara dos veces en la misma
pasada (142 → 942 → 1091). Corregido: `sysctl -f /etc/sysctl.conf` devuelve `rc=0`, sin
líneas `invalid integer`, y ambos blackhole quedan en `0`. **Cerrado.**

### Hallazgo 14 — Los RPC dinámicos de DC01 son efímeros

Los puertos `64818`, `64819`, `64826`, `64830` y `64838` pertenecen al rango efímero de
RPC y cambian entre arranques, igual que su PID. Cualquier comparación entre barridos debe
hacerse por nombre de servicio, no por número de puerto.

### Hallazgo 15 — `tcpwrapped` en 636 y 3269 no significa cerrado

nmap no completa el handshake TLS en el escaneo de versión, por eso etiqueta ambos puertos
como `tcpwrapped`. Ambos están abiertos y son necesarios (LDAPS y catálogo global sobre TLS).

### Hallazgo 16 — Superficie alcanzable de DC01 tras la corrección

21 puertos alcanzables antes del bloqueo, 20 después. El listener de 5357 sigue existiendo
en el host, pero ya no responde desde la VLAN 20.

---

## 11. Riesgo residual

| Riesgo | Host | Severidad | Justificación |
|---|---|---|---|
| 139/tcp NetBIOS legado expuesto | DC01 | Media | Superficie heredada, sin función necesaria en el dominio |
| 593/tcp RPC sobre HTTP legado | DC01 | Media | Protocolo obsoleto, vector de enumeración |
| 5985/tcp WinRM expuesto a toda la VLAN | DC01 | Alta | Ejecución remota con credenciales válidas |
| RPC dinámicos 648xx abiertos a la VLAN | DC01 | Media | Necesarios para AD, pero sin restricción por origen |
| Regla `http` muerta en el ruleset | WEB02 | Baja | No expone servicio, pero induce a error en auditoría |
| `blackhole=2` en WEB02 | WEB02 | Baja | Oculta el estado real de los puertos en auditoría |
| Bloqueo de 5357 solo local al host | DC01 | Baja | No hay control equivalente en la VLAN 20 |

---

## 12. Desviaciones de entorno

| ID | Desviación | Impacto | Tratamiento |
|---|---|---|---|
| D-01 | Gateway real `10.10.20.2`, no `10.10.20.1` | Afecta a `ignoreip` y a las pruebas de conectividad | Documentado; `ignoreip` incluye ambos |
| D-02 | `nmap -sS` en WEB01 devuelve `Permission denied` | Barridos incompletos desde WEB01 | Barridos ejecutados desde WEB02; documentado como artefacto de socket raw |
| D-03 | `10.10.20.1` es el adaptador del anfitrión en la red NAT de VMware, no el gateway | Dos hosts extra en `nmap -sn` | Identificados y excluidos del alcance |
| D-04 | `net.inet.tcp.blackhole=2` y `udp.blackhole=1` en WEB02 | `filtered` en lugar de `closed` en puertos sin listener | No se modifica: fuera del alcance del enunciado |
| D-05 | `sysctl.conf` de WEB01 con línea corrupta y entradas duplicadas | `udp.blackhole` no se aplicaba al arranque | Corregido y verificado con `rc=0` |
| D-06 | `sudo` configurado a mano vía `visudo`, grupo `wheel`, shell `tcsh` | Comandos documentados para `tcsh` y `root` directo | Documentado |
| D-07 | nmap 7.991 en FreeBSD 15.1-RELEASE | Nombres de servicio y salida ligeramente distintos de otras versiones | Documentado |

---

## 13. Checklist del enunciado (5.3)

| Paso | Requisito | Estado | Evidencia |
|---|---|---|---|
| 1 | Inventario de hosts de la VLAN 20 | Hecho | `nmap -sn 10.10.20.0/24` — 5 hosts |
| 2 | Barrido completo y `-sV` de DC01 y WEB01 | Hecho | `nmap -p-`, `nmap -sS -sV -T4 10.10.20.10,20` |
| 3 | Contraste con sockets en escucha | Hecho | `sockstat -4l` (WEB01, WEB02), `Get-NetTCPConnection` (DC01) |
| 4 | Tabla de puertos con justificación | Hecho | Sección 4 de este documento |
| 5 | Corrección de una exposición y verificación | Hecho | Hallazgo 6 — 5357 filtrado, dos ejecuciones |

---

## 14. Evidencias y archivos

| Archivo | Contenido |
|---|---|
| `/root/nmap_sn.txt` | Descubrimiento de hosts de la VLAN 20 |
| `/root/nmap_dc01_full.txt` | Barrido `-p-` de DC01 |
| `/root/nmap_web02_full.txt` | Barrido `-p-` de WEB02 |
| `/root/nmap_sV_dc01_web01.txt` | Escaneo de versión de DC01 y WEB01 |
| `/root/nmap_dc01_rpc_sv.txt` | Versión de los RPC dinámicos de DC01 |
| `/root/nmap_5357_despues.txt` | Rescan de 5357 tras la regla Block |
| `/root/pf_antes.txt`, `/root/pf_despues.txt` | Contadores PF antes y después del barrido |
| `/root/sesion_53.txt` | Grabación de sesión del ejercicio |

---

*Documento generado para el Ejercicio 5.3 del Lab 05 — caso BlueHarbor.*
