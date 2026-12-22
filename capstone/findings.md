# Capstone C.1 · Findings

Auditoría del 2026-12-22. Evidencias en `capstone/audit/`.

## Tabla de hallazgos

| ID | Fuente | Activo | Hallazgo | Evidencia |
|----|--------|--------|----------|-----------|
| F-01 | lynis-web01.txt | WEB01 | <sugerencia de Lynis sin aplicar> | lynis-web01.txt |
| F-02 | lynis-stor01.txt | STOR01 | Hardening index 67 (197 tests, 0 plugins) | lynis-stor01.txt |
| F-03 | nmap-web02.txt | 10.10.20.0/24 | <puerto abierto no justificado> | nmap-web02.txt |
| F-04 | checkov.txt | Repositorio | <check fallido> | checkov.txt |
| F-05 | gitleaks.txt | Historial Git | <secreto detectado o ninguno> | gitleaks.txt |
| F-06 | restic-snapshots.txt | Copias WEB01 | <antigüedad o retención> | restic-snapshots.txt |
| F-07 | supabase-security-advisor.png | bh-trackit-dev | <aviso del Advisor> | supabase-security-advisor.png |
| F-08 | github-security-tab.png | Repositorio | <alerta CodeQL o Dependabot> | github-security-tab.png |
| F-09 | lynis-stor01.txt | STOR01 | Sin software de detección de intrusiones | lynis-stor01.txt |
| F-10 | lynis-stor01.txt | STOR01 | Sin escáner de malware | lynis-stor01.txt |

## Detalle por fuente

### Lynis · WEB01
- Hardening index: <valor del grep>
- Sugerencias relevantes: <lista>

### Lynis · STOR01
- Hardening index: 67 (197 tests, 0 plugins, Lynis 3.1.7)
- Firewall: presente · Intrusion software: ausente · Malware scanner: ausente
- Avisos del propio Lynis: versión con más de 6 meses y sistema sin entrada en la base end-of-life
- Sugerencias relevantes: <las que salgan de lynis-report-stor01.dat>

### nmap · 10.10.20.0/24 desde WEB02
- Hosts activos: <lista>
- Puertos abiertos por host: <lista>

### Checkov
- Passed: <n> · Failed: <n> · Skipped: <n>

### gitleaks
- Resultado: <sin secretos | secreto en el commit X, rotado>

### restic
- Snapshots: <n> · Último: <fecha>

### Supabase Security Advisor
- Avisos por severidad: <n>

### GitHub Security
- Code scanning: <n> · Dependabot: <n> · Secret scanning: <n>

