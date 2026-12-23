# Lab 10 — Gobernanza, IAM y Compliance

Caso de estudio BlueHarbor (CESI International). Repositorio `blueharbor-infra`, rama `main`.

## 10.1 Gobernanza y remediación

Objetivo: fijar una convención de nombres verificable, validar las entradas de Terraform antes de aplicar, y cerrar los hallazgos de Checkov sobre la imagen y el manifiesto de TrackIt.

### 10.1.1 Convención de nombres

Patrón adoptado: `bh-<rol>-<iniciales>` para recursos con dueño identificable y `bh-<rol>-<entorno>` para recursos compartidos por entorno.

| Elemento | Regla |
| --- | --- |
| Prefijo | `bh-` obligatorio, en minúsculas |
| Rol | Abreviatura del dominio funcional: `net`, `app`, `db`, `iam`, `obs` |
| Sufijo | Iniciales del responsable (`fl`) o entorno (`dev`, `stg`, `prd`) |
| Caracteres | Solo minúsculas, dígitos y guion; sin guion inicial ni final |
| Longitud | Entre 6 y 32 caracteres |

Ejemplos: `bh-app-fl`, `bh-db-fl`, `bh-net-prd`, `bh-obs-dev`.

La regla se aplica a nombres de recursos, etiquetas `Name` y nombres de buckets, de modo que el nombre por sí solo identifique dominio y responsable sin consultar el repositorio.

### 10.1.2 Validaciones en Terraform

Las entradas variables se validan antes del `plan`, de forma que un valor inválido detiene la ejecución en lugar de propagarse al estado.

| Variable | Restricción | Efecto |
| --- | --- | --- |
| `initials` | Coincide con `^[a-z]{2,4}$` | Rechaza mayúsculas, dígitos, espacios y longitudes fuera de rango |
| `region` | Pertenece a la lista de regiones aprobadas | Rechaza regiones no habilitadas para el proyecto |

Evidencia de rechazo (pega aquí la salida real de tus dos pruebas):

```text
# terraform plan -var="initials=FL"
<salida del error de validación>

# terraform plan -var="region=us-east-1"
<salida del error de validación>
```

### 10.1.3 Escaneo Checkov inicial

Checkov 3.4.15 sobre `trackit/Dockerfile` y `k8s/trackit.yaml`: 1 fallo en la imagen y 15 fallos en el manifiesto.

| Check | Recurso | Hallazgo |
| --- | --- | --- |
| CKV_DOCKER_2 | Dockerfile | Falta `HEALTHCHECK` |
| CKV_K8S_14 | Deployment | Etiqueta de imagen `latest` o vacía |
| CKV_K8S_43 | Deployment | La imagen debe usar digest |
| CKV_K8S_21 | Deployment | Uso del namespace `default` |
| CKV_K8S_21 | Service | Uso del namespace `default` |
| CKV2_K8S_6 | Deployment | Pod sin `NetworkPolicy` asociada |
| CKV_K8S_29 | Deployment | Falta `securityContext` en Pod y contenedor |
| CKV_K8S_30 | Deployment | Falta `securityContext` en el contenedor |
| CKV_K8S_23 | Deployment | Admisión de contenedores root |
| CKV_K8S_40 | Deployment | UID bajo, riesgo de conflicto con el host |
| CKV_K8S_20 | Deployment | `allowPrivilegeEscalation` activo |
| CKV_K8S_22 | Deployment | Sistema de archivos escribible |
| CKV_K8S_37 | Deployment | Capacidades asignadas de más |
| CKV_K8S_28 | Deployment | Capacidad `NET_RAW` presente |
| CKV_K8S_31 | Deployment | `seccompProfile` sin `RuntimeDefault` |
| CKV_K8S_38 | Deployment | Token de ServiceAccount montado sin necesidad |

### 10.1.4 Remediaciones aplicadas

#### Dockerfile

| Check | Remediación | Estado |
| --- | --- | --- |
| CKV_DOCKER_2 | Instrucción `HEALTHCHECK` insertada antes de `CMD` | Corregido |

#### k8s/trackit.yaml

| Check | Remediación | Estado |
| --- | --- | --- |
| CKV_K8S_14 | Imagen fijada por digest `sha256:0ee106b8…` | Corregido |
| CKV_K8S_43 | `image: ghcr.io/floboscesi/trackit@sha256:0ee106b8…` | Corregido |
| CKV_K8S_21 | `Namespace` propio `trackit` y `namespace: trackit` en `Deployment` y `Service` | Corregido |
| CKV2_K8S_6 | `NetworkPolicy` con `podSelector app: trackit`, ingress TCP 8000 y egress DNS y 443 | Corregido |
| CKV_K8S_29 | `securityContext` a nivel de Pod con `runAsNonRoot` y `seccompProfile` | Corregido |
| CKV_K8S_30 | `securityContext` dentro del contenedor `trackit` | Corregido |
| CKV_K8S_23 | `runAsNonRoot: true` en Pod y contenedor | Corregido |
| CKV_K8S_40 | `runAsUser: 10001` y `runAsGroup: 10001` | Corregido |
| CKV_K8S_20 | `allowPrivilegeEscalation: false` | Corregido |
| CKV_K8S_22 | `readOnlyRootFilesystem: true` | Corregido |
| CKV_K8S_37 | `capabilities.drop: [ALL]` | Corregido |
| CKV_K8S_28 | Cubierto por `drop: [ALL]` | Corregido |
| CKV_K8S_31 | `seccompProfile.type: RuntimeDefault` en Pod y contenedor | Corregido |
| CKV_K8S_38 | `automountServiceAccountToken: false` | Corregido |

### 10.1.5 Resultado posterior

| Archivo | Pasados | Fallos |
| --- | --- | --- |
| `k8s/trackit.yaml` | 90 | 0 |
| `trackit/Dockerfile` | 48 | 0 |

Los 16 hallazgos iniciales quedaron cerrados sin suprimir checks ni usar `--skip-check`.

### 10.1.6 Excepciones aceptadas

Ninguna en el alcance de 10.1. Todos los hallazgos se resolvieron modificando el código, no silenciando la regla. Si en 10.2 o 10.3 aparece un check que no pueda corregirse, se documentará aquí con el identificador, el motivo técnico y la fecha de revisión.

### 10.1.7 Integración en CI

El escaneo debe ejecutarse en cada push, no solo en local. Job propuesto para `.github/workflows/`:

```yaml
  checkov:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: bridgecrewio/checkov-action@master
        with:
          directory: .
          framework: all
          soft_fail: false
```

Con `soft_fail: false` el pipeline falla si reaparece un hallazgo, lo que convierte la remediación en un control permanente.
