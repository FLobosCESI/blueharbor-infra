# Lab 04 · 4.5 · Script VM provisioning

Adaptación a VMware Workstation Pro del ejercicio 4.5 del workbook, escrito para VirtualBox.

## Objetivo

Crear una máquina virtual desde un script parametrizado (nombre, vCPU, RAM, ruta de la ISO) en lugar de hacerlo con clics, comprobarla en la interfaz gráfica y borrarla con un comando.

## Entorno

- Host Windows con VMware Workstation Pro en `C:\Program Files\VMware\VMware Workstation`.
- `vmrun.exe` versión 1.17.0, sin los subcomandos `createvm` ni `modifyvm`.
- `vmware-vdiskmanager.exe` para el disco virtual.
- Invitado FreeBSD 15.1, igual que WEB01 y WEB02.
- ISO `FreeBSD-15.1-RELEASE-amd64-dvd1.iso` (4,28 GB) en `C:\Users\Felipe\Downloads`.

## Carpeta por defecto

Leída en `Édition` > `Préférences…` > `Espace de travail`, campo « Emplacement par défaut pour les machines virtuelles »:

    C:\Users\Felipe\Documents\Virtual Machines

Es el equivalente de `VBoxManage list systemproperties` y su línea « Default machine folder ».

## Script

`lab04/provision.ps1`, 3404 octetos, commit `7201c68`.

Parámetros: `-Name`, `-Cpu`, `-Ram`, `-Iso` y `-BaseDir`, este último con la carpeta anterior como valor por defecto.

Secuencia de ejecución:

1. Valida los parámetros obligatorios y la presencia de `vmrun.exe` y `vmware-vdiskmanager.exe`.
2. Comprueba que la ISO y la carpeta base existen.
3. Rechaza la ejecución si el `.vmx` ya existe o si la VM figura registrada.
4. Crea el disco de 10 GB con `vmware-vdiskmanager`.
5. Escribe el `.vmx` con CPU, RAM, disco, CD y red.
6. Imprime el resumen y sale con `0`.

Códigos de salida: `0` éxito, `1` error de validación o de creación. Si falla la creación del disco, la carpeta a medias se elimina.

## Equivalencias VirtualBox a VMware

| Enunciado (VirtualBox) | Implementación (VMware Workstation) |
| --- | --- |
| `createvm --name --ostype --register` | Escritura del `.vmx` y apertura con `Fichier` > `Ouvrir…` |
| `--ostype Ubuntu_64` | `guestOS = "freebsd-64"` |
| `createmedium disk --size 10240` | `vmware-vdiskmanager -c -s 10GB -a lsilogic -t 0` |
| `storagectl SATA --controller IntelAhci` | `scsi0.virtualDev = "lsilogic"`, controlador `mpt` en FreeBSD |
| `storageattach --port 0 --device 0 --type hdd` | `scsi0:0.fileName` y `scsi0:0.deviceType = "disk"` |
| `storageattach --port 1 --type dvddrive` | `ide1:0`, que FreeBSD detecta como `cd0` |
| `modifyvm --cpus --memory` | `numvcpus` y `memsize` |
| `--nic1 natnetwork --nat-network1 BH-SRV` | `ethernet0.connectionType = "nat"`, red VMnet8 |
| `--paravirtprovider kvm` | Sin equivalente en VMware, no se aplica |
| `showvminfo --machinereadable` | `Select-String` sobre las claves del `.vmx` |
| `list vms` para rechazar duplicados | `Test-Path` del `.vmx` y `vmrun -T ws list` |
| `unregistervm --delete` | `vmrun -T ws deleteVM` |

## Pruebas ejecutadas

### Creación de lab-test

    cd "C:\Users\Felipe\blueharbor-infra\lab04"
    powershell -NoProfile -ExecutionPolicy Bypass -File ".\provision.ps1" -Name "lab-test" -Cpu 1 -Ram 1024 -Iso "C:\Users\Felipe\Downloads\FreeBSD-15.1-RELEASE-amd64-dvd1.iso"

Salida: `Virtual disk creation successful`, bloque `VM creada:` con `VMX`, `VMDK`, `CPU: 1`, `RAM: 1024 MB` e ISO, y `$LASTEXITCODE` en `0`.

### Verificación de las claves del .vmx

    Select-String -LiteralPath "C:\Users\Felipe\Documents\Virtual Machines\lab-test\lab-test.vmx" -Pattern "^(guestOS|numvcpus|memsize|ethernet0.connectionType)"

Resultado: `guestOS = "freebsd-64"`, `numvcpus = "1"`, `memsize = "1024"` y `ethernet0.connectionType = "nat"`. El `.vmdk` devuelve `True` en `Test-Path`.

### Comprobación en la interfaz

`Fichier` > `Ouvrir…` sobre `lab-test.vmx`: la VM aparece `Hors tension` con 1 procesador, 1 Go de memoria, disco SCSI de 10 Go, CD/DVD IDE y adaptador NAT.

### Mensaje de uso sin argumentos

    powershell -NoProfile -ExecutionPolicy Bypass -File ".\provision.ps1"

Salida: `Uso: .\provision.ps1 -Name <nombre> -Cpu <n> -Ram <MB> -Iso <ruta-ISO> [-BaseDir <carpeta>]`, con `$LASTEXITCODE` en `1`.

### Rechazo de una VM existente

    powershell -NoProfile -ExecutionPolicy Bypass -File ".\provision.ps1" -Name "lab-test" -Cpu 1 -Ram 1024 -Iso "C:\Users\Felipe\Downloads\FreeBSD-15.1-RELEASE-amd64-dvd1.iso"

Salida: `ERROR: la VM lab-test ya existe: C:\Users\Felipe\Documents\Virtual Machines\lab-test\lab-test.vmx`, con `$LASTEXITCODE` en `1` y sin tocar el disco existente.

### Borrado

    & "C:\Program Files\VMware\VMware Workstation\vmrun.exe" -T ws deleteVM "C:\Users\Felipe\Documents\Virtual Machines\lab-test\lab-test.vmx"

`$LASTEXITCODE` en `0`, `Test-Path` sobre la carpeta en `False` y `vmrun -T ws list` sin `lab-test`.

## Checkpoint

- El script crea `lab-test` con 1 vCPU y 1024 MB y termina con código `0`.
- `deleteVM` borra la VM sin errores y la carpeta desaparece del disco.
- El script rechaza una VM existente y muestra el uso cuando faltan argumentos.
- `lab04/provision.ps1` está committeado y publicado en `origin/main`.

## Notas y limitaciones

- `vmrun -T ws list` solo enumera las VM encendidas, así que su ausencia no prueba que una VM se haya borrado; la prueba es `Test-Path` sobre la carpeta.
- `deleteVM` devuelve `Error: Autorisations insuffisantes` si la pestaña de la VM sigue abierta en la interfaz. Hay que cerrarla con clic derecho sobre la pestaña > `Fermer l'onglet`.
- Tras el borrado, la entrada puede quedar en la `Bibliothèque`; se retira con clic derecho > `Retirer de la bibliothèque`.
- `--paravirtprovider kvm` del enunciado no tiene equivalente en VMware y no se aplica.
- El tipo de invitado es `freebsd-64` y no `Ubuntu_64`, porque el invitado del laboratorio es FreeBSD 15.1.
