# Create a lab VM in X:\PFA\vms from a verified cloud image.
# Always 1 CPU: 2-CPU VMs freeze under load on this PC (see docs/environment.md).
# Existing VMs are never modified: the script stops if the name is already used.
param(
    [Parameter(Mandatory)][ValidatePattern('^pfa-[a-z0-9-]+$')][string]$Name,
    [int]$MemoryMB = 1024,
    [int]$DiskMB = 10240,
    [ValidateSet('debian-13', 'kali')][string]$Image = 'debian-13',
    [Parameter(Mandatory)][ValidateSet('users', 'servers', 'admin')][string]$Zone,
    # Static address such as 10.10.20.10/24; leave empty to use pfSense's DHCP
    [string]$Address,
    # Port on 127.0.0.1 forwarded to the VM's SSH
    [Parameter(Mandatory)][int]$SshPort
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$vbox = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
$vmDir = "$root\vms\$Name"
$base = "$root\vms\base\$Image.vdi"

function Invoke-VBox {
    & $vbox @args
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage $($args[0]) failed" }
}

if ((& $vbox list vms) -match "^`"$Name`" ") { throw "VM $Name already exists" }
if (-not (Test-Path $base)) { throw "Missing base disk: $base" }

Invoke-VBox createvm --name $Name --ostype Debian_64 --basefolder "$root\vms" --register
Invoke-VBox modifyvm $Name --memory $MemoryMB --cpus 1 --graphicscontroller vmsvga --vram 16 `
    --audio-enabled off --nic1 nat --nictype1 virtio `
    --natpf1 "ssh,tcp,127.0.0.1,$SshPort,,22" `
    --nic2 intnet --intnet2 "pfa-$Zone" --nictype2 virtio `
    --uart1 0x3F8 4 --uartmode1 file "$vmDir\console.log"

$info = Invoke-VBox showvminfo $Name --machinereadable
$macs = 1, 2 | ForEach-Object { ($info -match "^macaddress$_=") -replace '.*="(.*)"', '$1' }

$seedArgs = @('--hostname', $Name, '--mgmt-mac', $macs[0], '--lab-mac', $macs[1], '--pubkey', "$root\secrets\lab_ed25519.pub", '--out', "$vmDir\seed.iso")
if ($Address) { $seedArgs += @('--address', $Address) }
& "$root\tools\venv\Scripts\python.exe" "$PSScriptRoot\make_seed.py" @seedArgs
if ($LASTEXITCODE -ne 0) { throw 'Seed ISO creation failed' }

Invoke-VBox clonemedium disk $base "$vmDir\$Name.vdi" --format VDI
Invoke-VBox modifymedium disk "$vmDir\$Name.vdi" --resize $DiskMB
Invoke-VBox storagectl $Name --name SATA --add sata --portcount 2
Invoke-VBox storageattach $Name --storagectl SATA --port 0 --device 0 --type hdd --medium "$vmDir\$Name.vdi"
Invoke-VBox storageattach $Name --storagectl SATA --port 1 --device 0 --type dvddrive --medium "$vmDir\seed.iso"
"Created $Name in zone $Zone (SSH on 127.0.0.1:$SshPort)"
