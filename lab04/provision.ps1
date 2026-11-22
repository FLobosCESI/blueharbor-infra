# lab04/provision.ps1 - Ejercicio 4.5 adaptado a VMware Workstation Pro + FreeBSD
# Equivalencias respecto al enunciado VirtualBox:
#   VBoxManage createvm --name --ostype --register  -> escritura del .vmx + Fichier > Ouvrir…
#   VBoxManage createmedium disk --size 10240       -> vmware-vdiskmanager -c -s 10GB -t 0
#   VBoxManage modifyvm --cpus --memory             -> numvcpus / memsize en el .vmx
#   VBoxManage modifyvm --nic1 natnetwork BH-SRV    -> ethernet0.connectionType = "nat" (VMnet8)
#   VBoxManage showvminfo --machinereadable         -> lectura de claves del .vmx
#   VBoxManage unregistervm --delete                -> vmrun -T ws deleteVM
#   --ostype Ubuntu_64                              -> guestOS = "freebsd-64"
#   --paravirtprovider kvm                          -> sin equivalente en VMware (no se aplica)
param(
    [string]$Name,
    [int]$Cpu,
    [int]$Ram,
    [string]$Iso,
    [string]$BaseDir = "C:\Users\Felipe\Documents\Virtual Machines"
)

$vmrun = "C:\Program Files\VMware\VMware Workstation\vmrun.exe"
$vdisk = "C:\Program Files\VMware\VMware Workstation\vmware-vdiskmanager.exe"

if ([string]::IsNullOrWhiteSpace($Name) -or $Cpu -le 0 -or $Ram -le 0 -or
    [string]::IsNullOrWhiteSpace($Iso)) {
    Write-Host "Uso: .\provision.ps1 -Name <nombre> -Cpu <n> -Ram <MB> -Iso <ruta-ISO> [-BaseDir <carpeta>]"
    exit 1
}

foreach ($tool in @($vmrun, $vdisk)) {
    if (-not (Test-Path -LiteralPath $tool)) {
        Write-Host "ERROR: no se encuentra $tool"
        exit 1
    }
}

if (-not (Test-Path -LiteralPath $Iso)) {
    Write-Host "ERROR: no se encuentra la ISO: $Iso"
    exit 1
}

if (-not (Test-Path -LiteralPath $BaseDir)) {
    Write-Host "ERROR: no existe la carpeta base: $BaseDir"
    exit 1
}

$dir  = Join-Path $BaseDir $Name
$vmx  = Join-Path $dir "$Name.vmx"
$vmdk = Join-Path $dir "$Name.vmdk"

if (Test-Path -LiteralPath $vmx) {
    Write-Host "ERROR: la VM $Name ya existe: $vmx"
    exit 1
}

$listed = & $vmrun -T ws list 2>$null
if ($listed -match [regex]::Escape("$Name.vmx")) {
    Write-Host "ERROR: $Name ya esta registrada en el inventario de Workstation."
    exit 1
}

New-Item -ItemType Directory -Path $dir -Force | Out-Null

& $vdisk -c -s 10GB -a lsilogic -t 0 "$vmdk"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $vmdk)) {
    Write-Host "ERROR: fallo vmware-vdiskmanager al crear el disco."
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

$vmxContent = @"
.encoding = "UTF-8"
config.version = "8"
virtualHW.version = "20"
displayName = "$Name"
guestOS = "freebsd-64"
numvcpus = "$Cpu"
cpuid.coresPerSocket = "1"
memsize = "$Ram"
scsi0.present = "TRUE"
scsi0.virtualDev = "lsilogic"
scsi0:0.present = "TRUE"
scsi0:0.fileName = "$Name.vmdk"
scsi0:0.deviceType = "disk"
ide1:0.present = "TRUE"
ide1:0.fileName = "$Iso"
ide1:0.deviceType = "cdrom-image"
ide1:0.startConnected = "TRUE"
ethernet0.present = "TRUE"
ethernet0.connectionType = "nat"
ethernet0.virtualDev = "e1000"
ethernet0.addressType = "generated"
floppy0.present = "FALSE"
"@

Set-Content -LiteralPath $vmx -Value $vmxContent -Encoding ASCII

Write-Host "VM creada:"
Write-Host "  VMX:  $vmx"
Write-Host "  VMDK: $vmdk"
Write-Host "  CPU:  $Cpu"
Write-Host "  RAM:  $Ram MB"
Write-Host "  ISO:  $Iso"
exit 0