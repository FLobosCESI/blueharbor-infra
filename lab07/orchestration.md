# Lab 07 · 7.3 · Gestión de configuración y orquestación

**Autor:** Felipe Lobos
**Fecha:** 2026-12-10
**Nodo de control:** WEB01 (10.10.20.20), Ansible core 2.21.5 (`py312-ansible` 14.4.0)
**Hosts gestionados:** web01 (conexión local) y web02 (10.10.20.21, SSH con la clave ed25519 de WEB01)

## La diferencia

| | Gestión de configuración (7.2, `web.yml`) | Orquestación (7.3, `rolling.yml`) |
|---|---|---|
| Pregunta que responde | ¿Cómo debe **estar** cada servidor? | ¿En qué **orden** y con qué **condiciones** se aplica un cambio en varios servidores? |
| Unidad | Un host: paquetes, archivos, servicios, firewall | El conjunto: lotes, comprobaciones, criterios de parada |
| Ejecución | Todos los hosts en paralelo (`forks = 10`) | Un host por lote (`serial: 1`) |
| Éxito | El estado declarado se cumple; la segunda ejecución da `changed=0` | Cada lote pasa su health check antes de seguir con el siguiente |
| Ante un fallo | Ese host falla y los demás terminan igual | Se detiene todo (`max_fail_percentage: 0`); los hosts que faltan no se tocan |

La gestión de configuración describe un **estado deseado** y Ansible lo hace cumplir de forma idempotente. La orquestación coordina un **proceso** entre varias máquinas: en qué orden, qué se comprueba entre paso y paso y cuándo hay que parar. En la práctica se combinan: el playbook de orquestación reutiliza las mismas tareas idempotentes (la plantilla `index.html.j2`), pero las envuelve en lotes y comprobaciones.

## Evidencia

### 7.2 · Configuración e idempotencia

| Ejecución | web01 | web02 |
|---|---|---|
| `ansible-playbook web.yml -K` (primera) | ok=8 changed=7 failed=0 | ok=8 changed=7 failed=0 |
| `ansible-playbook web.yml -K` (segunda) | ok=6 **changed=0** | ok=6 **changed=0** |
| `ansible-playbook web.yml -K -e trackit_version=1.0.1` | changed=2 (plantilla y handler *Reload nginx*) | changed=2 |

- `curl http://10.10.20.20` devuelve `Host: web01` y `curl http://10.10.20.21` devuelve `Host: web02`.
- `curl http://10.10.20.21:9100/metrics` desde WEB01 devuelve métricas; desde el anfitrión (10.10.20.1) se queda en timeout. La regla `600` de ipfw solo deja entrar al 9100 desde 10.10.20.20.

### 7.3 · Rolling update

| Ejecución | Resultado |
|---|---|
| `ansible-playbook rolling.yml -K` (1.1.0) | Dos lotes (`PLAY` web01 y luego `PLAY` web02); cada uno pasa *Health check* y *All assertions passed* |
| nginx detenido en web02 con `ansible web02 -b -K -m service -a "name=nginx state=stopped"` | — |
| `ansible-playbook rolling.yml -K -e trackit_version=1.2.0` | web01: ok=4 changed=1 failed=0. web02: *Health check* falla con `Connection refused` (status -1), `NO MORE HOSTS LEFT`, ok=2 changed=1 **failed=1** |
| `ansible web02 -b -K -m service -a "name=nginx state=started"` | nginx vuelve a responder en web02 |

## Lo que muestra el fallo

1. El primer lote (web01) se actualizó y se verificó antes de tocar web02.
2. El fallo de web02 detuvo la ejecución. Con más servidores, los que quedaban en la cola no se habrían tocado y seguirían sirviendo la versión anterior.
3. **Límite del playbook:** la plantilla de web02 se copió **antes** del health check (`changed=1`). Al volver a arrancar nginx, web02 sirvió la 1.2.0 sin que nadie la hubiera verificado. En producción se resolvería así:
   - comprobar el host **antes** de desplegar (`pre_tasks`) y sacarlo del balanceador durante el cambio;
   - envolver despliegue y verificación en `block`/`rescue` para restaurar la versión anterior si la verificación falla;
   - volver a ejecutar el rolling completo tras arreglar el host, en lugar de levantar el servicio a mano.

## Desviaciones

| ID | Workbook | Entorno real |
|---|---|---|
| D-25 | VMs del lab en el disco del anfitrión | El disco interno se llenó y las VMs se perdieron durante la migración a un HDD externo (borrado accidental). WEB01 y WEB02 se reconstruyeron y se configuran con Ansible. La documentación de los labs 00 a 06 está intacta en GitHub |
| D-26 | WEB01 y WEB02 con Ubuntu | GhostBSD 26.3 (base FreeBSD 15.1-RELEASE-p6), con el escritorio desactivado (`lightdm_enable=NO`). WEB02 es un clon completo de WEB01 con hostname, IP y claves de host propias |
| D-27 | `apt`, `prometheus-node-exporter`, `/var/www/html` | `community.general.pkgng`, `node_exporter`, `/usr/local/www/nginx` |
| D-28 | `ansible_python_interpreter=/usr/bin/python3` | `/usr/local/bin/python3.12` |
| D-29 | `community.general.ufw` para el 9100 | ipfw, el firewall nativo de GhostBSD (no trae el script de arranque de PF). Reglas en `templates/ipfw.rules.j2` y activadas con `community.general.sysrc` (`firewall_type=/etc/ipfw.rules`). La regla `250 … established` mantiene vivas las sesiones SSH al reiniciar ipfw |
| D-30 | `ssh web02 sudo systemctl stop nginx` | `ansible web02 -b -K -m service -a "name=nginx state=stopped"` |
