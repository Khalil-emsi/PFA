# Create a Debian lab VM in X:\PFA\vms from the verified Debian cloud image.
# Existing VMs are never modified: the script stops if the name is already used.
param(
    [Parameter(Mandatory)][ValidatePattern('^pfa-[a-z0-9-]+$')][string]$Name,
    [int]$MemoryMB = 1024,
    [int]$Cpus = 1,
    [int]$DiskMB = 10240,
    # Internal VirtualBox network for adapter 2, with its static address
    [string]$InternalNet,
    [string]$Address,
    # Port on 127.0.0.1 forwarded to the VM's SSH
    [Parameter(Mandatory)][int]$SshPort
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$vbox = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
$vmDir = "$root\vms\$Name"
$base = "$root\vms\base\debian-13.vdi"

function Invoke-VBox {
    & $vbox @args
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage $($args[0]) failed" }
}

if ((& $vbox list vms) -match "^`"$Name`" ") { throw "VM $Name already exists" }
if (-not (Test-Path $base)) { throw "Missing base disk: $base" }

Invoke-VBox createvm --name $Name --ostype Debian_64 --basefolder "$root\vms" --register
Invoke-VBox modifyvm $Name --memory $MemoryMB --cpus $Cpus --graphicscontroller vmsvga --vram 16 `
    --audio-enabled off --nic1 nat --nictype1 virtio `
    --natpf1 "ssh,tcp,127.0.0.1,$SshPort,,22" `
    --uart1 0x3F8 4 --uartmode1 file "$vmDir\console.log"
if ($InternalNet) {
    Invoke-VBox modifyvm $Name --nic2 intnet --intnet2 $InternalNet --nictype2 virtio
}

$seedArgs = @('--hostname', $Name, '--pubkey', "$root\secrets\lab_ed25519.pub", '--out', "$vmDir\seed.iso")
if ($Address) { $seedArgs += @('--address', $Address) }
& "$root\tools\venv\Scripts\python.exe" "$PSScriptRoot\make_seed.py" @seedArgs
if ($LASTEXITCODE -ne 0) { throw 'Seed ISO creation failed' }

Invoke-VBox clonemedium disk $base "$vmDir\$Name.vdi" --format VDI
Invoke-VBox modifymedium disk "$vmDir\$Name.vdi" --resize $DiskMB
Invoke-VBox storagectl $Name --name SATA --add sata --portcount 2
Invoke-VBox storageattach $Name --storagectl SATA --port 0 --device 0 --type hdd --medium "$vmDir\$Name.vdi"
Invoke-VBox storageattach $Name --storagectl SATA --port 1 --device 0 --type dvddrive --medium "$vmDir\seed.iso"
"Created $Name (SSH on 127.0.0.1:$SshPort)"
