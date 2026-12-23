# Lab 10.4 · Mapa de cumplimiento y responsabilidad compartida

Repositorio: `FLobosCESI/blueharbor-infra` · Caso BlueHarbor · CESI 2026

## 1. Controles implementados durante el curso

Funciones de NIST CSF 2.0: Govern (GV), Identify (ID), Protect (PR), Detect (DE), Respond (RS), Recover (RC).
Temas del Anexo A de ISO/IEC 27001:2022: organisational, people, physical, technological.

| # | Control | NIST CSF 2.0 | ISO/IEC 27001:2022 | Archivo de evidencia en el repositorio |
|---|---|---|---|---|
| 1 | ACL de sistema de ficheros en STOR01 | PR | technological | `lab05/segmentation.md` |
| 2 | Firewall de host IPFW en WEB01 y WEB02 (ufw no aplica en FreeBSD) | PR | technological | `lab05/segmentation.md` |
| 3 | Acceso SSH solo por clave, sin contraseña | PR | technological | `lab03/hardening.md` |
| 4 | Política de contraseñas del dominio por GPO | PR | technological | `lab02/audit.md` |
| 5 | fail2ban sobre los servicios expuestos | DE | technological | `lab05/incident-report.md` |
| 6 | Suricata como IDS en el segmento de servidores | DE | technological | `lab05/incident-report.md` |
| 7 | Copias de seguridad con restic y copia off-site | RC | technological | `capstone/findings.md` (F-06) |
| 8 | Políticas RLS en las tablas de Supabase | PR | technological | `lab10/access-matrix.md` |
| 9 | Teams, roles y rulesets en GitHub | GV | organisational | `lab10/governance.md` |
| 10 | Checkov integrado en el pipeline de CI | ID | technological | `capstone/audit/checkov.txt` y workflow de CI |
| 11 | Secret scanning y push protection en el repositorio | DE | technological | `lab10/evidence/gitleaks.txt` |
| 12 | MFA en GitHub, Vercel y Supabase | PR | organisational | `lab10/governance.md` |
| 13 | Rotación del token de Vercel tras la fuga simulada | RS | technological | `lab10/evidence/vercel-token-old.txt` y `lab10/evidence/vercel-token-new.txt` |
| 14 | Inventario de secretos con rotación documentada | ID | organisational | `lab10/secrets.md` |
| 15 | Security Advisor, Dependabot y CodeQL | DE | technological | `lab10/evidence/security-advisor.md` |

Quince controles, por encima del mínimo de doce que pide el checkpoint.

### Cómo completar las rutas pendientes

Las filas 1 a 7 corresponden a laboratorios anteriores y la ruta exacta depende de cómo los guardaste. Lista los candidatos con:

```bash
cd /workspaces/blueharbor-infra
git ls-files | grep -Ei 'ufw|fail2ban|suricata|restic|acl|gpo|ssh'
```


## 2. Responsabilidad compartida

| Aspecto | Vercel | Supabase | GitHub Codespaces |
|---|---|---|---|
| Quién parchea el sistema operativo | Vercel: el runtime y la infraestructura subyacente son suyos; tú solo eliges la versión del framework | Supabase: el motor Postgres y el sistema operativo del servidor gestionado | GitHub: la imagen del Codespace se actualiza desde el catálogo; tú decides cuándo reconstruirla |
| Quién filtra la red | Vercel: borde, CDN y TLS del proveedor | Supabase: red del proyecto gestionado; el acceso a la base lo limitas tú con la configuración de red y las claves | GitHub: la red del contenedor; tú decides qué puertos publica la aplicación |
| Quién cifra los datos en reposo | Vercel: cifrado del almacenamiento del proveedor | Supabase: cifrado del volumen gestionado; las copias y los buckets también | GitHub: el volumen del Codespace; el contenido del repositorio lo cifra GitHub en su almacenamiento |
| Quién decide los accesos | Tú: miembros del equipo, tokens y variables de entorno del proyecto | Tú: usuarios, roles, políticas RLS y claves de API; el proveedor solo aporta el mecanismo | Tú: permisos del repositorio, secrets de Codespaces y quién puede abrir un Codespace |

Lectura del cuadro: el proveedor se ocupa de la plataforma y tú de la identidad, la configuración y los datos. Ningún proveedor decide por ti quién entra ni qué fila puede leer.

## 3. Conclusión

El mapa cubre quince controles con evidencia enlazada y la vista de responsabilidad compartida de las tres plataformas. El checkpoint de 10.4 se cumple cuando las rutas pendientes quedan sustituidas por archivos reales y el Advisor no tiene hallazgos sin corregir ni justificar.
