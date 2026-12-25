# Create the pfSense VM: adapter 1 = WAN (NAT), then one adapter per zone.
# pfSense sees them as em0 (WAN), em1 (users), em2 (servers), em3 (admin).
# Emulated Intel cards on purpose: with virtio, forwarded traffic drops to about 2 Mbit/s.
param(
    [Parameter(Mandatory)][string]$Iso,
    [int]$MemoryMB = 2048
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$vbox = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
$name = 'pfa-pfsense'
$vmDir = "$root\vms\$name"

function Invoke-VBox {
    & $vbox @args
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage $($args[0]) failed" }
}

if ((& $vbox list vms) -match "^`"$name`" ") { throw "VM $name already exists" }
$Iso = (Resolve-Path $Iso).Path

Invoke-VBox createvm --name $name --ostype FreeBSD_64 --basefolder "$root\vms" --register
Invoke-VBox modifyvm $name --memory $MemoryMB --cpus 1 --graphicscontroller vmsvga --vram 16 `
    --audio-enabled off --boot1 disk --boot2 dvd --rtc-use-utc on `
    --nic1 nat --nictype1 82540EM `
    --nic2 intnet --intnet2 pfa-users --nictype2 82540EM `
    --nic3 intnet --intnet3 pfa-servers --nictype3 82540EM `
    --nic4 intnet --intnet4 pfa-admin --nictype4 82540EM

# Reachable from this PC only. pfSense forwards 2210-2219 to the VMs.
Invoke-VBox modifyvm $name --natpf1 'ssh,tcp,127.0.0.1,2200,,22'
Invoke-VBox modifyvm $name --natpf1 'web,tcp,127.0.0.1,8443,,443'
foreach ($port in 2210..2213) {
    Invoke-VBox modifyvm $name --natpf1 "vm$port,tcp,127.0.0.1,$port,,$port"
}

Invoke-VBox createmedium disk --filename "$vmDir\$name.vdi" --size 16384 --format VDI
Invoke-VBox storagectl $name --name SATA --add sata --portcount 2
Invoke-VBox storageattach $name --storagectl SATA --port 0 --device 0 --type hdd --medium "$vmDir\$name.vdi"
Invoke-VBox storageattach $name --storagectl SATA --port 1 --device 0 --type dvddrive --medium $Iso
"Created $name"
