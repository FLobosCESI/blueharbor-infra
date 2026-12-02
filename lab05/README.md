# lab05 · Infrastructure security

Auditoría, segmentación, detección y respuesta a incidentes sobre el laboratorio BlueHarbor.

**Autor:** Felipe Lobos
**Entorno:** VMware Workstation · WEB01 y WEB02 en FreeBSD 15.1-RELEASE · DC01 en Windows Server 2022 · Packet Tracer para la red de la sede

## Entregables

| Ejercicio | Fichero | Contenido | Estado |
|---|---|---|---|
| 5.1 | [`risk-register.md`](risk-register.md) | Inventario de 9 activos con C/I/A y 6 riesgos ordenados con control existente y propuesto | Hecho |
| 5.2 | [`bh-hq-secured.pkt`](bh-hq-secured.pkt) | Topología de Packet Tracer con la ACL `USERS-IN` en R-HQ y `access-class 10` en las VTY | Hecho |
| 5.2 | [`segmentation.md`](segmentation.md) | Zonas, matriz de flujos origen → destino, servicios permitidos y riesgo residual | Hecho |
| 5.3 | [`exposure.md`](exposure.md) | Barridos nmap de DC01, WEB01 y WEB02, tabla de puertos keep/filter/close y cierre de 5357/tcp en DC01 | Hecho |
| 5.4 | [`intrusion-detection.md`](intrusion-detection.md) | Suricata 8.0.7 con ET Open y regla propia ICMP; fail2ban con acción PF | Hecho |
| 5.5 | [`incident-report.md`](incident-report.md) | Simulacro del 2026-12-02: línea de tiempo de 17 eventos, detección, contención, lecciones y acciones | Hecho |

## Resultados clave

- **Segmentación:** la VLAN Users no alcanza Admins ni Management; el SSH a los switches queda limitado a la VLAN Admins.
- **Exposición:** WEB01 solo expone 22/tcp. DC01 pasa de 21 a 20 puertos alcanzables tras bloquear WSD (5357/tcp).
- **Detección:** Suricata detecta la firma `uid=0(root)` y la regla ICMP propia, pero **no** detecta un SYN scan simple. PF lo registra en `pflog`.
- **Bloqueo:** fail2ban banea a WEB02 tras 4 fallos SSH atribuibles. Las conexiones cortadas antes del intercambio de saludo no se cuentan.
- **Hallazgo posterior:** SSH aceptaba contraseña y login de root en WEB01 y WEB02. Corregido el 2026-12-02 (`incident-report.md` §9.1).

## Acciones abiertas

Las acciones A1 a A5 de `incident-report.md` (umbral de escaneo en Suricata, `pflog` centralizado, `mode = aggressive`, `UseDNS no`, `LoginGraceTime 30`) quedan pendientes para el Lab 07 y el Capstone. A6 y A7 están hechas.

## Desviaciones de entorno

El workbook supone Ubuntu 24.04 en VirtualBox. Las diferencias (PF en lugar de `ufw`, `pkg`/`service` en lugar de `apt`/`systemctl`, captura pcap en lugar de `af-packet`, gateway NAT de VMware en 10.10.20.2, shell `tcsh`) están documentadas como D-01 a D-16, repartidas entre `exposure.md`, `intrusion-detection.md` e `incident-report.md`.
