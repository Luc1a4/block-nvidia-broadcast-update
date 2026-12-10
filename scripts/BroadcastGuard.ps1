# Privileged NVIDIA Broadcast hosts/firewall block. Installed to C:\ProgramData\GB-Guards and run by the boot task as SYSTEM.
#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$RuleUI  = 'Block NVIDIA Broadcast Update Check (UI)'
$RuleOTA = 'Block NVIDIA Broadcast Update Check (OTA)'
$DefaultUI  = 'C:\Program Files\NVIDIA Corporation\NVIDIA Broadcast\NVIDIA Broadcast UI.exe'
$DefaultOTA = 'C:\Program Files\NVIDIA Corporation\NVIDIA Broadcast\NvVirtualCamera\NvBroadcastInstallerOTAUtility.exe'
$HostsPath = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
$HostsMarker = 'Block NVIDIA Broadcast update check'
$HostsWanted = @('127.0.0.1 ota.nvidia.com','::1 ota.nvidia.com')

$ui=$null;$ota=$null
$key='HKLM:\SOFTWARE\NVIDIA Corporation\Global\NvBroadcast'
if(Test-Path $key){ $p=(Get-ItemProperty $key -EA SilentlyContinue).RBXAppPath; if($p -and (Test-Path $p)){ $ui=$p } }
if(-not $ui -and (Test-Path $DefaultUI)){ $ui=$DefaultUI }
if($ui){ $cand=Join-Path (Split-Path $ui) 'NvVirtualCamera\NvBroadcastInstallerOTAUtility.exe'; if(Test-Path $cand){ $ota=$cand } }
if(-not $ota -and (Test-Path $DefaultOTA)){ $ota=$DefaultOTA }

$raw=[IO.File]::ReadAllLines($HostsPath)
$out=New-Object System.Collections.Generic.List[string]
$i=0
while($i -lt $raw.Length){
  $line=$raw[$i]
  if($line -match [regex]::Escape($HostsMarker)){
    $i++; while($i -lt $raw.Length -and ($raw[$i] -match 'ota\.nvidia\.com' -or $raw[$i] -match '^\s*$')){ $i++ }; continue
  }
  if($line -match '(?i)^\s*(127\.0\.0\.1|0\.0\.0\.0|::1)\s+ota\.nvidia\.com\b'){ $i++; continue }
  $out.Add($line); $i++
}
while($out.Count -gt 0 -and $out[$out.Count-1] -eq ''){ [void]$out.RemoveAt($out.Count-1) }
$out.Add(''); $out.Add("# $HostsMarker"); foreach($w in $HostsWanted){ $out.Add($w) }
$tmp=$HostsPath+'.tmp.broadcastblock'
[IO.File]::WriteAllLines($tmp,$out,[Text.Encoding]::ASCII)
[IO.File]::Copy($tmp,$HostsPath,$true)
[IO.File]::Delete($tmp)
& ipconfig /flushdns | Out-Null

function Ensure-BlockRule($DisplayName,$Program,$Description){
  if(-not $Program){ return }
  $rule=Get-NetFirewallRule -DisplayName $DisplayName -EA SilentlyContinue | Select-Object -First 1
  if($rule){
    $app=($rule|Get-NetFirewallApplicationFilter).Program
    if(($rule.Action -ne 'Block') -or ($rule.Enabled -ne 'True') -or ($rule.Direction -ne 'Outbound') -or ($app -ne $Program)){
      Set-NetFirewallRule -DisplayName $DisplayName -Action Block -Enabled True -Profile Any -EA Stop
      $rule|Get-NetFirewallApplicationFilter|Set-NetFirewallApplicationFilter -Program $Program -EA Stop
    }
    return
  }
  New-NetFirewallRule -DisplayName $DisplayName -Direction Outbound -Action Block -Program $Program -Profile Any -Enabled True -Description $Description | Out-Null
}
if($ui){ Ensure-BlockRule $RuleUI $ui 'Blocks NVIDIA Broadcast UI.exe from reaching ota.nvidia.com. Effective only when Windows Firewall itself is on.' }
if($ota){ Ensure-BlockRule $RuleOTA $ota 'Blocks NvBroadcastInstallerOTAUtility.exe outbound update traffic only. Effective only when Windows Firewall itself is on.' }
