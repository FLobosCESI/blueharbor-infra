# Lab 05.2 · Segmentación de red — matriz de flujos

## Zonas

| Zona | VLAN | Subred | Gateway | Dispositivos |
|---|---|---|---|---|
| ADMIN | 10 | 10.10.10.0/24 | 10.10.10.1 | PC-A1 (SW-ACC2 Fa0/11-15) |
| SERVERS | 20 | 10.10.20.0/24 | 10.10.20.1 | SRV-DC 10.10.20.10 (SW-ACC2 Fa0/21-24) |
| USERS | 30 | 10.10.30.0/24 | 10.10.30.1 | PC-U1, PC-U2 (SW-ACC1 Fa0/1-10) |
| MGMT | 99 | 10.10.99.0/24 | 10.10.99.1 | SW-DIST .11, SW-ACC1 .12, SW-ACC2 .13 |
| WAN | — | 10.255.0.0/30 | — | R-HQ .1 ↔ R-WH1 .2 |
| WH1 | — | 10.20.40.0/24 | 10.20.40.1 | PC-WH1 |

## Matriz origen → destino

| Origen \ Destino | ADMIN | SERVERS | USERS | MGMT | WAN / WH1 |
|---|---|---|---|---|---|
| ADMIN | — | Permitido | Permitido | Permitido | Permitido |
| SERVERS | Permitido | — | Permitido | Permitido | Permitido |
| USERS | **Denegado** | Permitido | Permitido | **Denegado** | Permitido |
| MGMT | Permitido | Permitido | Permitido | — | Permitido |
| WAN / WH1 | Permitido | Permitido | Permitido | Permitido | — |

## Servicios permitidos por flujo

| Flujo | Servicios | Control que lo aplica |
|---|---|---|
| USERS → SERVERS | DNS 53, HTTP 80, HTTPS 443, SMB 445, SSH 22 | `USERS-IN` línea `permit ip any any` |
| USERS → WAN / WH1 | ICMP, resto de IP | `USERS-IN` línea `permit ip any any` |
| USERS → ADMIN | ninguno (incluido ICMP) | `USERS-IN` deny 10.10.30.0/24 → 10.10.10.0/24 |
| USERS → MGMT | ninguno (incluido ICMP y SSH) | `USERS-IN` deny 10.10.30.0/24 → 10.10.99.0/24 |
| ADMIN → switches .11/.12/.13 | SSH 22 | `access-class 10 in` en VTY (ACL 10) |
| SERVERS → switches .11/.12/.13 | ninguno | `access-class 10 in` en VTY (ACL 10) |
| ADMIN → SERVERS | todos | sin ACL (permitido por defecto) |

## Implementación

- `USERS-IN`: ACL extendida, aplicada **in** en `R-HQ Gig0/0.30`. Es stateless: solo filtra el tráfico que entra desde la VLAN 30.
- ACL 10: estándar, `permit 10.10.10.0 0.0.0.255`, aplicada con `access-class 10 in` en `line vty 0 4` y `line vty 5 15` de SW-ACC1 y SW-DIST. Filtra el acceso a las líneas VTY, no el tránsito.
- SW-ACC2 (10.10.99.13): VTY sin `access-class`, fuera del alcance del enunciado. Control pendiente.

## Evidencias de las pruebas

| Prueba | Origen | Resultado |
|---|---|---|
| ping 10.10.20.10 | PC-U1 | 4/4, permitido |
| ping 10.10.10.10 | PC-U1 | Destination host unreachable desde 10.10.30.1 |
| ping 10.10.99.10 | PC-U1 | Destination host unreachable desde 10.10.30.1 |
| ssh 10.10.99.12 / .11 | PC-A1 (VLAN 10) | sesión abierta |
| ssh 10.10.99.12 / .11 | SRV-DC (VLAN 20) | rechazado por ACL 10 en la VTY |

## Flujos no restringidos (riesgo residual)

- SERVERS → USERS y SERVERS → ADMIN sin filtro: un servidor comprometido alcanza cualquier zona.
- MGMT → cualquier zona sin filtro: no hay plano de gestión separado de extremo a extremo.
- `line con 0` sin contraseña ni `login` en los tres switches: la consola física anula la ACL 10.
