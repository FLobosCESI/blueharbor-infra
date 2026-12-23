# Hallazgos

| ID | Evidencia | Alcance | Hallazgo | Fuente |
|---|---|---|---|---|
| F-01 | lynis-web01.txt | WEB01 | HTTP-6710: nginx sirve TrackIt por HTTP sin HTTPS; nmap confirma 80/tcp abierto y ningún 443 | lynis-web01.txt |
| F-02 | lynis-stor01.txt | STOR01 | Hardening index 67 (197 tests, 0 plugins) | lynis-stor01.txt |
| F-03 | nmap-web02.txt | 10.10.20.0/24 | 514/tcp (syslogd) abierto en WEB01 y STOR01, escuchando en todas las interfaces (*) | nmap-web02.txt |
| F-04 | checkov.txt | Repositorio | CKV2_ANSIBLE_1 falla en ansible/rolling.yml:15-24 (health check por HTTP) | checkov.txt |
| F-05 | gitleaks.txt | Historial Git | Ninguno: 51 commits analizados sin secretos (349.15 KB, 1.3 s) | gitleaks.txt |
| F-06 | restic-snapshots.txt | Copias WEB01 | 3 snapshots, último 2026-12-17 01:38:30, tags daily y daily,weekly | restic-snapshots.txt |
| F-07 | supabase-security-advisor.png | bh-trackit-dev | Leaked Password Protection Disabled en Auth: 1 advertencia, 0 errores, 0 sugerencias | supabase-security-advisor.png |
| F-08 | github-security-tab.png | Repositorio | Secret scanning habilitado: 0 alertas abiertas y 0 cerradas; Dependabot alerts habilitado: 0 abiertas y 0 cerradas; Code scanning muestra 0 alertas abiertas y 0 cerradas, pero CodeQL no está configurado | GitHub Security and quality |
| F-09 | lynis-stor01.txt | STOR01 | Sin software de detección de intrusiones | lynis-stor01.txt |
| F-10 | lynis-stor01.txt | STOR01 | Sin escáner de malware | lynis-stor01.txt |

## Detalle por fuente

### Lynis - WEB01
- Hardening index: 66
- Advertencias: ninguna
- Sugerencias relevantes: AUTH-9218, AUTH-9328, FILE-6310, NAME-4404, HTTP-6710, LOGG-2154, ACCT-2754, FILE-7524, HOME-9304, KRNL-6000, HRDN-7222, HRDN-7230

### Lynis - STOR01
- Hardening index: 67
- Advertencias: SHLL-6202, PKGS-7381
- Sugerencias relevantes: AUTH-9218, AUTH-9328, FILE-6310, NAME-4404, NAME-4408, LOGG-2154, ACCT-2754, FILE-7524, HOME-9304, KRNL-6000, HRDN-7222, HRDN-7230

### Nmap - WEB02
- Hosts activos: 10.10.20.1, 10.10.20.2, 10.10.20.20, 10.10.20.21, 10.10.20.30
- Puertos abiertos por host: WEB01 22,80,514,3000,9090 · WEB02 22,80,9100 · STOR01 22,111,514,2049

### Checkov
- Passed: 1 · Failed: 1 · Skipped: 0
- Falla CKV2_ANSIBLE_1 en ansible/rolling.yml:15-24 (health check por HTTP)
- Nota: solo 2 checks evaluados; el alcance de la ejecución fue estrecho

### gitleaks
- Resultado: sin secretos en 51 commits (349.15 KB, 1.3 s)

### restic
- Snapshots: 3 · Último: 2026-12-17 01:38:30 · Tags: daily, daily,weekly

### Supabase Security Advisor
- Avisos por severidad: 0 errores · 1 advertencia · 0 sugerencias (Leaked Password Protection Disabled en Auth)

### GitHub Security
- Code scanning: no habilitado · Dependabot: desactivado · Secret scanning: 0 alertas abiertas y 0 cerradas


### Notas de la auditoria C.1 (integradas del remoto)

Auditoría del 2026-12-22. Evidencias en `capstone/audit/`.
| ID | Fuente | Activo | Hallazgo | Evidencia |
| F-01 | lynis-web01.txt | WEB01 | <sugerencia de Lynis sin aplicar> | lynis-web01.txt |
| F-03 | nmap-web02.txt | 10.10.20.0/24 | <puerto abierto no justificado> | nmap-web02.txt |
| F-04 | checkov.txt | Repositorio | <check fallido> | checkov.txt |
| F-05 | gitleaks.txt | Historial Git | <secreto detectado o ninguno> | gitleaks.txt |
| F-06 | restic-snapshots.txt | Copias WEB01 | <antigüedad o retención> | restic-snapshots.txt |
| F-07 | supabase-security-advisor.png | bh-trackit-dev | <aviso del Advisor> | supabase-security-advisor.png |
| F-08 | github-security-tab.png | Repositorio | <alerta CodeQL o Dependabot> | github-security-tab.png |
- Hardening index: <valor del grep>
- Sugerencias relevantes: <lista>
- Hardening index: 67 (197 tests, 0 plugins, Lynis 3.1.7)
- Firewall: presente · Intrusion software: ausente · Malware scanner: ausente
- Avisos del propio Lynis: versión con más de 6 meses y sistema sin entrada en la base end-of-life
- Sugerencias relevantes: <las que salgan de lynis-report-stor01.dat>
- Hosts activos: <lista>
- Puertos abiertos por host: <lista>
- Passed: <n> · Failed: <n> · Skipped: <n>
- Resultado: <sin secretos | secreto en el commit X, rotado>
- Snapshots: <n> · Último: <fecha>
- Avisos por severidad: <n>
- Code scanning: <n> · Dependabot: <n> · Secret scanning: <n>

## C.2 · Priorización L × I

Escala del lab05: L 1-4, Impacto 1-4, Riesgo = L × I (1-16).

| Hallazgo | Amenaza | L | I | Riesgo |
| --- | --- | --- | --- | --- |
| F-07 | Credential stuffing contra el Auth público de Supabase con contraseñas filtradas | 3 | 3 | 9 |
| F-01 | Intercepción de credenciales y datos de TrackIt por HTTP sin TLS | 2 | 3 | 6 |
| F-08 | Vulnerabilidad o secreto sin detectar en un repo público | 2 | 3 | 6 |
| F-09 | Intrusión en STOR01 sin detección (sin IDS) | 2 | 2 | 4 |
| F-10 | Malware en STOR01 sin antimalware | 2 | 2 | 4 |
| F-03 | Inyección o inundación de logs por 514/tcp en todas las interfaces | 2 | 2 | 4 |
| F-04 | Despliegue defectuoso sin health check (CKV2_ANSIBLE_1) | 2 | 2 | 4 |

Top 3 seleccionado: F-07, F-01, F-08. F-02 es métrica agregada; F-05 y F-06 son controles operativos, no riesgos.

### C.2 · Remediación (antes/después)

**F-07 · Supabase Leaked Password Protection — no remediado (limitación de plan).**
Antes: Security Advisor en bh-trackit-dev mostraba 0 errores y 1 advertencia (Leaked Password Protection Disabled).
Intento: Authentication → Sign In / Providers → "Prevent use of leaked passwords" → Save. Error: la función requiere plan Pro o superior; el guardado falla y el ajuste queda desactivado.
Después: sin cambio; la advertencia persiste. Riesgo aceptado por limitación del plan actual.

**F-01 · TrackIt por HTTP sin TLS — verificado como mitigado, sin cambio de configuración.**
Antes: hallazgo de C.1 apuntaba a exposición de la app por HTTP.
Verificación: curl -I contra http://bh-trackit-fl.vercel.app devuelve 308 Permanent Redirect hacia https; contra https responde HTTP/2 200. Vercel termina TLS en el borde y redirige todo el tráfico HTTP.
Después: control existente confirmado. Evidencia: capstone/audit/f01-tls.txt.

**F-08 · Code scanning no habilitado y Dependabot desactivado — remediado.**
Antes: Security tab mostraba Secret scanning activo (0 abiertas, 0 cerradas), Code scanning no habilitado y Dependabot desactivado (github-security-tab.png).
Remediación: Settings → Code security → activar Dependabot alerts y CodeQL default setup (Default); el primer análisis se ejecutó automáticamente.
Después: Security → Code scanning: 0 alertas abiertas y 0 cerradas; CodeQL Default setup con análisis reciente. Evidencia: capstone/audit/f08-codeql-setup.png y capstone/audit/f08-codeql-alerts.png.
