# Install the NVIDIA Broadcast update-popup block.
# Primary: hosts entry for ota.nvidia.com only.
# Backup: outbound firewall rules (used if Windows Firewall is later turned on).
# Boot task (SYSTEM) restores the hosts entry if it is removed; logon task closes the popup if it still appears.
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [string]$BootTaskName = 'BroadcastUpdateBlock-Guard',
    [string]$LogonTaskName = 'BroadcastUpdateBlock-LogonWatch',
    [string]$LogonUser = "$env:USERDOMAIN\$env:USERNAME",
    [string]$ProtectedDir = 'C:\ProgramData\GB-Guards'
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

$srcGuard = Join-Path $here 'BroadcastGuard.ps1'
if (-not (Test-Path $srcGuard)) { throw "BroadcastGuard.ps1 not found at $srcGuard" }
New-Item -ItemType Directory -Force -Path $ProtectedDir | Out-Null
$protPs1 = Join-Path $ProtectedDir 'BroadcastGuard.ps1'
Copy-Item $srcGuard $protPs1 -Force
& $protPs1

$watchVbs = Join-Path $here 'Watch.vbs'
$bootAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$protPs1`""
$logonAction = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument "//B //NoLogo `"$watchVbs`""
$bootTrigger = New-ScheduledTaskTrigger -AtStartup
$logonTrigger = New-ScheduledTaskTrigger -AtLogOn -User $LogonUser
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -Hidden
$sys = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$user = New-ScheduledTaskPrincipal -UserId $LogonUser -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName $BootTaskName -Action $bootAction -Trigger $bootTrigger -Settings $settings -Principal $sys -Force | Out-Null
Register-ScheduledTask -TaskName $LogonTaskName -Action $logonAction -Trigger $logonTrigger -Settings $settings -Principal $user -Force | Out-Null

Write-Output "Installed hosts block + tasks $BootTaskName / $LogonTaskName"
Select-String -Path (Join-Path $env:SystemRoot 'System32\drivers\etc\hosts') -Pattern 'ota\.nvidia\.com' | ForEach-Object { $_.Line }
Get-NetFirewallProfile | ForEach-Object { Write-Output ("FirewallProfile $($_.Name) Enabled=$($_.Enabled)") }