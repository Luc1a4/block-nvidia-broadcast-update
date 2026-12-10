# Remove the NVIDIA Broadcast update-popup block. Leaves Broadcast itself,
# its effects, and its autostart task unchanged.
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [string]$BootTaskName = 'BroadcastUpdateBlock-Guard',
    [string]$LogonTaskName = 'BroadcastUpdateBlock-LogonWatch',
    [string]$ProtectedDir = 'C:\ProgramData\GB-Guards'
)
$ErrorActionPreference = 'SilentlyContinue'
Get-NetFirewallRule -DisplayName 'Block NVIDIA Broadcast Update Check *' | Remove-NetFirewallRule
Unregister-ScheduledTask -TaskName $BootTaskName -Confirm:$false
Unregister-ScheduledTask -TaskName $LogonTaskName -Confirm:$false

$HostsPath = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
$HostsMarker = 'Block NVIDIA Broadcast update check'
if (Test-Path $HostsPath) {
    $raw = [IO.File]::ReadAllLines($HostsPath)
    $out = New-Object System.Collections.Generic.List[string]
    $i = 0
    while ($i -lt $raw.Length) {
        $line = $raw[$i]
        if ($line -match [regex]::Escape($HostsMarker)) {
            $i++
            while ($i -lt $raw.Length -and ($raw[$i] -match 'ota\.nvidia\.com' -or $raw[$i] -match '^\s*$')) { $i++ }
            continue
        }
        $out.Add($line)
        $i++
    }
    while ($out.Count -gt 0 -and $out[$out.Count - 1] -eq '') { [void]$out.RemoveAt($out.Count - 1) }
    [IO.File]::WriteAllLines($HostsPath, $out, [Text.Encoding]::ASCII)
    & ipconfig /flushdns | Out-Null
}

if (Test-Path $ProtectedDir) { Remove-Item $ProtectedDir -Recurse -Force }
Write-Output 'Removed hosts entries, firewall rules, and guard tasks'
