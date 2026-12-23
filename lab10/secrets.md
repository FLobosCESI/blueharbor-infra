# Lab 10.3 · Inventario de secretos

## Evidencia del escaneo

- `lab10/evidence/gitleaks.txt` — gitleaks sobre todo el historial: 50 commits escaneados, 0 hallazgos.
- `lab10/evidence/vercel-token-baseline.txt` — plan de referencia con el token antiguo: `0 to add, 2 to change, 0 to destroy`.
- `lab10/evidence/vercel-token-old.txt` — plan tras borrar `bh-terraform`: `forbidden - Not authorized` al leer el equipo `team_0jhtEYQIUZjbUnOXXD0pAfn`.
- `lab10/evidence/vercel-token-new.txt` — plan tras actualizar `VERCEL_API_TOKEN` y reiniciar el Codespace: `0 to add, 2 to change, 0 to destroy`.

## Secretos en el state de Terraform

`cloud/platform/terraform.tfstate` contiene `database_password` en claro (2 apariciones según `grep -c`). Está excluido por `.gitignore:2:*.tfstate` y `git log --all -- cloud/platform/terraform.tfstate` no devuelve ningún commit: el state nunca estuvo versionado. En producción se sustituye por un backend remoto cifrado.

## Inventario

| Secreto | Dónde vive | Quién puede leerlo | Cómo se rota | Qué pasa si se filtra |
|---|---|---|---|---|
| `VERCEL_API_TOKEN` | Secret de Codespaces, inyectado como variable de entorno | Cualquier proceso del Codespace; propietario de la cuenta Vercel | Account Settings > Tokens: borrar `bh-terraform`, crear otro con scope del equipo `blueharbor` y 30 días, actualizar el secret en GitHub y reiniciar el Codespace | Control del equipo: crear y borrar proyectos, leer y escribir variables de entorno, desplegar código en producción |
| `SUPABASE_ACCESS_TOKEN` | Secret de Codespaces | Procesos del Codespace; propietario de la cuenta Supabase | Account > Access Tokens: revocar y generar otro, actualizar el secret y reiniciar | Crear, pausar o borrar proyectos y organizaciones; rotar claves de API |
| Contraseña de `bh-trackit-dev` (`db_password`) | Gestor de contraseñas; `TF_VAR_db_password` en memoria; en claro en el state | Quien tenga el state o el gestor | `ALTER ROLE` en el SQL Editor, actualizar el gestor y regenerar el state | Conexión directa a Postgres como `postgres`, sin pasar por RLS |
| Clave publicable (`anon` / publishable, `SUPABASE_KEY`) | Variable de entorno en Vercel; `$SB_KEY` en el Codespace | Pública por diseño, viaja en el cliente | Project Settings > API Keys: rotar la clave publicable y redesplegar | Nada por sí sola: RLS decide qué filas se leen o escriben |
| Clave `service_role` | Solo en el panel de Supabase; nunca en TrackIt ni en Git | Propietario del proyecto | Project Settings > API Keys: rotar la clave secreta | Salta RLS por completo: lectura y escritura total de la base |
| Access key S3 de Supabase | Gestor de contraseñas; perfil `supabase` de la CLI en WEB01 | `root` en WEB01 y quien lea el perfil | Storage > Settings > S3 connection: revocar la pareja y crear otra | Lectura y escritura de los buckets, incluidos los backups off-site |
| Contraseña de restic | Gestor de contraseñas; `/root/.restic-pass` en WEB01 con modo 600 | `root` en WEB01 y el gestor | `restic key add` y `restic key remove` sobre el repositorio | Con la copia off-site, descifrado completo de los backups; sin la copia, inútil |
| `ops@blueharbor.test` | Supabase Authentication > Users | El usuario y el administrador del proyecto | Reset password en el panel; el rol va en `raw_app_meta_data` | Inserción y actualización de envíos con rol `ops` |
| `viewer@blueharbor.test` | Supabase Authentication > Users | El usuario y el administrador del proyecto | Reset password en el panel | Lectura de los envíos permitidos por RLS, sin escritura |
| Claves SSH de `opsadmin` para WEB01, WEB02 y STOR01 | `~/.ssh` del portátil y `authorized_keys` de las VM | Propietario del portátil | `ssh-keygen` con un par nuevo, sustituir la línea en `authorized_keys` y retirar la vieja | Acceso administrativo a las tres máquinas |
| Contenido de `terraform.tfstate` | `cloud/platform/terraform.tfstate`, ignorado por Git | Cualquiera con acceso al fichero local | `terraform destroy` y recrear, o migrar a backend remoto cifrado | Contraseña de la base y metadatos de todos los recursos en claro |

## Reglas de manejo

Ningún valor secreto se escribe en este archivo ni en el repositorio. Los secretos de ejecución viven en los secrets de Codespaces o en variables `TF_VAR_*` de la sesión, y los de larga vida en el gestor de contraseñas. Cualquier secreto que aparezca en un log, una captura o un commit se considera comprometido y se rota antes de continuar.
