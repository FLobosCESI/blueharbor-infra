# Lab 10.4 · Security Advisor, Dependabot y CodeQL

Proyecto Supabase: `bh-trackit-dev` · Repositorio: `FLobosCESI/blueharbor-infra`

## 1. Security Advisor de Supabase

Ruta: Supabase Dashboard > proyecto `bh-trackit-dev` > **Advisors** > **Security Advisor**.

Rellena una fila por cada hallazgo que muestre el panel, con su nivel tal como aparece (ERROR, WARN o INFO). No borres filas: si el panel no muestra ningún hallazgo, deja la tabla con una sola fila que diga «sin hallazgos» y la fecha de la comprobación.

| # | Hallazgo | Nivel | Objeto afectado | Acción | Motivo o corrección aplicada |
|---|---|---|---|---|---|
| 1 |  |  |  |  |  |
| 2 |  |  |  |  |  |
| 3 |  |  |  |  |  |
| 4 |  |  |  |  |  |
| 5 |  |  |  |  |  |

Fecha de la comprobación:

### Verificación posterior

Tras corregir lo que corresponda en el SQL Editor, vuelve a abrir **Advisors > Security Advisor** y anota el resultado:

- Hallazgos antes:
- Hallazgos después:
- Captura o nota de la segunda pasada:

## 2. Dependabot y CodeQL

Ruta: GitHub > repositorio > **Settings** > **Code security**.

| Función | Estado | Fecha de activación | Resultado |
|---|---|---|---|
| Dependabot alerts |  |  |  |
| CodeQL default setup |  |  |  |

Lenguajes detectados por CodeQL:

Recuento de alertas en la pestaña **Security**:

- Code scanning:
- Dependabot:

Decisión sobre cada alerta abierta (corregida o justificada):

## 3. Checkov antes y después de 10.1

| Momento | Passed | Failed | Skipped | Archivo de evidencia |
|---|---|---|---|---|
| Antes de 10.1 |  |  |  | `checkov-results.txt` |
| Después de 10.1 |  |  |  | `lab10/evidence/checkov-after.txt` |

Reglas que pasaron a *passed* con los arreglos de `k8s/trackit.yaml` y `trackit/Dockerfile`: imagen fijada por digest en lugar de `:latest`, `runAsNonRoot`, `allowPrivilegeEscalation: false`, `readOnlyRootFilesystem`, `drop: ALL` y `seccompProfile: RuntimeDefault`.

Comandos usados:

```bash
checkov -d . --compact 2>&1 | tee lab10/evidence/checkov-after.txt
grep -E "Passed checks|Failed checks|Skipped checks" lab10/evidence/checkov-after.txt
grep -E "Passed checks|Failed checks|Skipped checks" checkov-results.txt
```

## 4. Conclusión

Estado del checkpoint: cada hallazgo del Advisor queda corregido o justificado, Dependabot y CodeQL están activos, y el recuento de Checkov muestra la mejora respecto a la situación anterior a 10.1.
