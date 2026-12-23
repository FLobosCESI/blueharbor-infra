# BlueHarbor — Dossier

> **Caso:** BlueHarbor Logistics · CESI International, Cloud Computing & DevOps 2026\
> **Repositorio:** `FlobosCESI/blueharbor-infra`\
> **Autor:** Felipe Lobos\
> **Estado:** Capstone C.3 — dossier en consolidación

## Architecture

### Máquinas virtuales

| VM | Función | Sistema | Red de servidores | Red de almacenamiento | Estado |
|---|---|---|---|---|---|
| DC01 | Active Directory, DNS y destino iSCSI | Windows Server 2025 Evaluation | `10.10.20.10` | `172.16.30.10` | Configurada en Lab 02; confirmar estado actual |
| WEB01 | Nginx, Ansible, Prometheus, Grafana y colector rsyslog | GhostBSD 26.3 (FreeBSD 15.1-RELEASE-p6) | `10.10.20.20` | `172.16.30.20` | Operativa |
| WEB02 | Nodo web secundario, pruebas y Kubernetes/Docker | Clon de WEB01 | `10.10.20.21` | `172.16.30.21` | Operativa |
| STOR01 | NFS, iSCSI y almacenamiento de backups | Clon de WEB01 | `10.10.20.30` | `172.16.30.30` | Operativa |

> Confirmar los detalles de OS, CPU, RAM, discos, direcciones y estado contra `lab04/capacity.md`, `lab04/networks.md` y la configuración actual de las VMs antes de entregar.

### Red

| Segmento | CIDR | Propósito |
|---|---|---|
| VLAN 10 ADMIN | `10.10.10.0/24` | Administración |
| VLAN 20 SERVERS | `10.10.20.0/24` | Servidores; gateway de referencia `10.10.20.1` |
| VLAN 30 USERS | `10.10.30.0/24` | Equipos de usuarios |
| VLAN 99 MGMT | `10.10.99.0/24` | Gestión de switches |
| WAN HQ–WH1 | `10.255.0.0/30` | Enlace entre sedes |
| WH1 LAN | `10.20.40.0/24` | Red del almacén |
| BH-STORAGE | `172.16.30.0/24` | Red interna dedicada a NFS/iSCSI |

La topología y el direccionamiento de referencia están en `lab01/`. La segmentación y los controles del laboratorio de seguridad están documentados en `lab05/segmentation.md` y `lab05/exposure.md`.

### Seguridad de red y detección (Lab 05)

La evidencia del ejercicio de incidente registra IPFW bloqueando tráfico del escaneo y Suricata detectando la firma HTTP del simulacro; fail2ban baneó a WEB02 tras intentos SSH. Véase `lab05/incident-report.md` y la evidencia del capstone. No describir `ufw` como firewall implementado en estos hosts sin verificarlo: la plataforma documentada para WEB01/WEB02 es FreeBSD y el firewall de host en WEB01 y WEB02 es IPFW (pf no está instalado).

### Almacenamiento y particionado

STOR01 proporciona NFS para datos compartidos y iSCSI para el volumen de bloques. El diseño del lab incluye RAID 1 y LVM; las rutas reales, discos y exports deben confirmarse en `lab08/` antes de afirmar detalles operativos.

### Snapshots

WEB02 y STOR01 se construyeron como clones vinculados del snapshot de WEB01 descrito en Lab 04. Un snapshot local no sustituye una copia de seguridad independiente. La dependencia de clones implica conservar el disco/snapshot base mientras se usen.

### Vista cloud (Lab 06)

Terraform gestiona el proyecto de Vercel y el proyecto de Supabase. TrackIt se sirve desde Vercel y consume la API REST de Supabase usando la clave pública `anon` a través de la variable de entorno `SUPABASE_KEY`; nunca debe usarse la clave `service_role` en la aplicación.

| Componente | Servicio | Gestión declarativa/evidencia |
|---|---|---|
| Aplicación TrackIt | Vercel | `cloud/platform/main.tf` |
| Base de datos y API | Supabase | `cloud/platform/main.tf`, `lab10/access-matrix.md` |
| Entorno de trabajo | GitHub Codespaces | `lab06/iac.md`, `lab06/usage.md` |

Los tokens y variables sensibles deben permanecer fuera del repositorio. El estado de Terraform puede contener secretos y no se versiona.

### Flujo de una petición de TrackIt

1. El cliente solicita la página o el endpoint de TrackIt servido por Vercel.
2. La aplicación consulta Supabase mediante REST para recuperar un envío.
3. Supabase aplica RLS y devuelve únicamente lo permitido por las políticas.

### Automatización, monitoreo y logs (Lab 07)

Ansible configura WEB01 y WEB02 desde WEB01. Prometheus recoge métricas de los exporters; Grafana presenta paneles y alertas. rsyslog centraliza logs de WEB02 en WEB01. Los procedimientos y evidencias se encuentran en `ansible/`, `lab07/` y el runbook de Operations.

### Almacenamiento (Lab 08)

El lab define almacenamiento de bloques local en STOR01, NFS, iSCSI y una copia cifrada con restic en almacenamiento off-site privado. Los snapshots de restic y su última fecha constan en `capstone/findings.md` (F-06); el repositorio de datos, rutas y retención exactos deben verificarse en el runbook/evidencia de Lab 08.

### Contenedores y Kubernetes (Lab 09)

TrackIt se empaqueta en una imagen Docker con usuario no root y puede ejecutarse con Compose junto a Redis. El manifiesto de Kubernetes está en `k8s/trackit.yaml`.

Comportamiento verificado: seis peticiones se repartieron entre tres pods; al borrar un pod, el Deployment lo reemplazó y mantuvo 3/3; `kubectl scale` subió a cinco réplicas y volvió a tres. El cambio de versión a 1.3.0 y `kubectl rollout undo` restauraron la 1.2.0. En el release fallido con una etiqueta inexistente, los pods nuevos quedaron en `ErrImagePull`/`ImagePullBackOff`, la versión anterior siguió sirviendo y el rollback restauró 3/3.

### CI/CD (Lab 09)

GitHub Actions ejecuta pruebas y construye/publica la imagen de TrackIt en GHCR. El workflow versionado está en `.github/workflows/`. La política y el estado de los checks deben verificarse en GitHub antes de entregar.

## Operations

### Acceso SSH a WEB01

Conectar desde el host mediante el puerto de reenvío configurado en VirtualBox, usando la clave SSH del operador. La configuración exacta del host y el usuario está en `~/.ssh/config`; no documentar contraseñas ni claves privadas aquí. Desde el Codespace no se asume acceso directo a la red privada de VirtualBox.

### Runbook del health check

El health check y su unidad/timer se configuraron en Lab 03. Antes de usar comandos específicos, confirmar en WEB01 el sistema init y la ruta de la unidad: el estado actual del host se reporta como GhostBSD/FreeBSD, mientras el procedimiento del workbook describe Ubuntu/systemd. Registrar el procedimiento realmente instalado en `lab03/` y no mezclar comandos Linux con FreeBSD.

### Hardening aplicado en WEB01

El dossier previo registra índices Lynis de 60 antes y 66 después para WEB01. Las evidencias de auditoría están en `capstone/audit/lynis-web01.txt`; confirmar allí las medidas concretas aplicadas. El acceso SSH debe permanecer limitado a clave si esa configuración se conserva en el host actual.

### Usuarios y permisos

- Active Directory: administrar usuarios, grupos y permisos de recursos compartidos desde DC01, siguiendo el modelo AGDLP descrito en `lab02/agdlp.md`.
- Supabase: aplicar el acceso por roles y RLS descrito en `lab10/access-matrix.md`.
- NFS: el acceso depende de UID/GID y de las opciones del export; consultar la configuración vigente de `lab08/nas.md`.

### Respuesta a incidentes (Lab 05)

1. Preservar logs y evidencias antes de cambiar reglas o reiniciar servicios.
2. Registrar hora UTC, origen, destino y evidencia asociada.
3. Contener el origen usando el control realmente activo (IPFW/fail2ban, según el host y el incidente).
4. Verificar que no hubo autenticación exitosa ni cambios no autorizados.
5. Documentar impacto, recuperación y acciones pendientes en `lab05/incident-report.md`.

El simulacro concluyó sin compromiso. La cronología, alcance y limitaciones están descritos en el informe de incidente.

### Desplegar TrackIt (Lab 06)

El despliegue de la aplicación se realiza mediante el flujo de Git/Vercel. Verificar el resultado en Vercel y en `/health`. No incluir tokens en comandos compartidos, capturas ni archivos versionados.

### Cambiar un ajuste (Lab 06)

1. Modificar el código Terraform pertinente en `cloud/platform/`.
2. Exportar las variables de sesión requeridas desde los secrets del Codespace; no imprimir sus valores.
3. Ejecutar `terraform init` si cambió la configuración de providers.
4. Ejecutar `terraform plan` y revisar el plan antes de aplicar.
5. Ejecutar `terraform apply` solo tras validar el cambio.
6. Comprobar el recurso en el proveedor y registrar el cambio.
7. No versionar `terraform.tfstate`, archivos `.tfvars` ni secretos.

### Desplegar un cambio con Ansible (Lab 07)

1. Ejecutar primero `ansible-playbook <playbook> -K --check --diff`.
2. Revisar el diff y confirmar inventario/hosts.
3. Ejecutar el playbook real.
4. Repetirlo para comprobar idempotencia (`changed=0` cuando no hay cambios pendientes).
5. Comprobar servicio y health check en ambos nodos.

Usar el nombre real del playbook y las opciones vigentes en `ansible/`.

### Leer el dashboard (Lab 07)

Abrir Grafana y revisar el dashboard de Node Exporter para WEB01 y WEB02. Comprobar que los targets estén disponibles en Prometheus y revisar alertas activas. Los puertos/URLs de acceso dependen del reenvío configurado en el host.

### Dónde están los logs (Lab 07)

Los logs remotos de WEB02 se centralizan en WEB01 conforme a la configuración rsyslog de `lab07/logging.md`. Para investigar, conservar el intervalo temporal y consultar también los logs locales de autenticación y del servicio afectado.

### Copia de seguridad y restauración (restic)

**Evidencia disponible:** `capstone/findings.md` registra 3 snapshots de restic; última fecha indicada: 2026-12-17 01:38:30; tags reportados: `daily` y `weekly`. El workbook describe el flujo de Lab 08: repositorio cifrado en el recurso NFS de STOR01 y sincronización off-site al bucket privado `backups`.

**Antes de operar:** confirmar el repositorio y las variables en el entorno real. El workbook usa `RESTIC_REPOSITORY=/mnt/shared/restic-web01` y `RESTIC_PASSWORD_FILE=/root/.restic-pass`; verificar esos valores en el host. No inventar ni sustituir el secreto de restic.

1. Comprobar que el repositorio está accesible y listar snapshots: `restic snapshots`.
2. Verificar integridad según el procedimiento aprobado: `restic check`.
3. Para una restauración de prueba, elegir el snapshot correcto y restaurar a un directorio temporal separado; validar los archivos antes de copiarlos al servicio.
4. Para recuperar desde la copia off-site, descargar primero el repositorio al destino temporal y validar que `restic snapshots` lo puede leer con el secreto recuperado del gestor de contraseñas.
5. Registrar snapshot elegido, archivos restaurados, validación y hora UTC. No ejecutar borrados, `forget`/`prune` ni sincronización con `--delete` sin verificar destino, retención y copia off-site.

El comando exacto de backup/restauración debe ajustarse al host y repositorio que existan ahora; no se afirma que los placeholders de instrucciones sean comandos ya probados.

### Release y rollback (Lab 09)

La evidencia observada en Kubernetes consta en Architecture.

1. Revisar el manifiesto `k8s/trackit.yaml` y la imagen/tag que se va a desplegar.
2. Aplicar el cambio mediante el método utilizado en el laboratorio (manifiesto versionado o `kubectl set env` para el cambio de `APP_VERSION`).
3. Esperar a que `kubectl rollout status deployment/trackit` finalice y comprobar pods, servicio y `/health`.
4. Si el release falla, confirmar el error en pods/eventos y ejecutar `kubectl rollout undo deployment/trackit`; esperar de nuevo el rollout y verificar que el servicio vuelve a responder.
5. Registrar versión anterior/nueva y evidencia. No usar una etiqueta ni una versión que no exista en el registro.

El laboratorio verificó rollback de 1.3.0 a 1.2.0 con 3/3 réplicas.

### Arrancar y parar recursos cloud (Lab 06)

| Recurso/acción | Parar o retirar | Iniciar o recuperar |
|---|---|---|
| GitHub Codespace | `gh codespace stop` al finalizar la sesión (o detener el Codespace desde GitHub) | Reanudar el Codespace desde GitHub; comprobar que cargó los secrets necesarios sin imprimirlos |
| Supabase Free | Puede pausarse automáticamente tras un periodo de inactividad, según la evidencia de Lab 06 | Reanudar desde el panel de Supabase y comprobar la API de TrackIt |
| Vercel/Supabase gestionados por Terraform | No borrar desde el panel si Terraform mantiene el estado; para teardown usar el procedimiento C.4 y revisar el plan | Cambios ordinarios: ejecutar `terraform plan` y, tras revisarlo, `terraform apply` |

No ejecutar `terraform destroy` como acción de parada rutinaria: el teardown final es C.4 y elimina recursos/datos.

## Risks

### Hallazgos de Lynis no corregidos (Lab 03)

Los hallazgos y su justificación deben corresponder a `capstone/findings.md` y a las auditorías bajo `capstone/audit/`. No afirmar que un hallazgo está corregido sin evidencia posterior.

### Registro de riesgos y exposición (Lab 05)

El registro completo está en `lab05/risk-register.md`; la exposición de servicios, en `lab05/exposure.md`. Adjuntar aquí la priorización vigente, manteniendo las mismas puntuaciones y estados que las fuentes.

### Riesgos abiertos tras el Lab 05

- Confirmar el alcance real de los servicios expuestos y que las reglas activas correspondan al sistema operativo actual.
- Conservar la evidencia del incidente y corregir cualquier limitación de logging documentada en `lab05/incident-report.md`.
- Probar periódicamente la restauración; la existencia de snapshots no demuestra por sí sola que los datos puedan recuperarse.

### Riesgos cloud (Lab 06)

| Riesgo | Consecuencia | Control/acción documentado |
|---|---|---|
| Cuota de Codespaces agotada | Sin entorno temporal para Terraform | Límite de gasto configurado y detención al finalizar sesiones, según `lab06/usage.md` |
| Pausa del proyecto Supabase Free | Las consultas de TrackIt pueden fallar mientras la API de salud sigue respondiendo | Reanudar desde el panel y comprobar la aplicación |
| Fuga de token de Vercel/Supabase | Acceso a recursos según los permisos del token | Secrets del Codespace, privilegio mínimo y rotación; revisar `lab10/secrets.md` y evidencias |
| Clave de base de datos expuesta | Acceso no autorizado según privilegios | Usar solo la clave pública `anon` en TrackIt y aplicar RLS; nunca usar `service_role` en el cliente |

Los valores de gasto y cuotas deben citarse desde la evidencia actual de `lab06/usage.md`; no copiar estimaciones antiguas como si fueran vigentes.

### Riesgos de almacenamiento y recuperación (Lab 08)

- Pérdida de STOR01 o de la copia local: depender de una sincronización off-site comprobada y del secreto de restic guardado fuera del servidor.
- Corrupción o restauración incompleta: validar integridad y probar restauración a un destino temporal.
- Borrado accidental en sincronización: confirmar origen/destino antes de usar `--delete`.
- RPO/RTO: consultar `lab08/dr-plan.md`; no atribuir objetivos que no estén documentados.

### Riesgos tras la reconstrucción y el Lab 07

Los riesgos de automatización, monitoreo y logging deben quedar vinculados a evidencia y responsables en el registro principal. Confirmar que las configuraciones del repositorio coinciden con las de los nodos actuales.

### Cumplimiento y responsabilidad compartida (Lab 10)

El mapa de controles y responsabilidad compartida está en `lab10/compliance-map.md`. La versión de entrega debe reemplazar cada «ruta a confirmar» por evidencia real y comprobar todos los enlaces. La evidencia de restic disponible se registra en `capstone/findings.md` (F-06), pero la fila de backups debe identificar también el artefacto de Lab 08 que demuestre configuración/restore si existe.

### Hallazgos del capstone y evidencia antes/después

El inventario y la priorización están en `capstone/findings.md`. Incluir las evidencias antes/después de las tres remediaciones seleccionadas para C.2, con enlaces a `capstone/audit/`. No marcar C.3 listo hasta que las referencias existan y la comprobación final esté hecha.

## Costs

Cerrado en C.4 (teardown 2026-12-23): crédito/uso observado, recursos retirados, verificación de dashboards y revocación de credenciales en `dossier/costs.md`. Línea base y cierre del Lab 06 en `lab06/usage.md`. Sin secretos ni montos inventados.
