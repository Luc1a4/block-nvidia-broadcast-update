# 屏蔽NVIDIA Broadcast更新 launcher.
# No argument: status dialog with Apply / Remove. /apply  /undo  /status  /silent
# Exit codes: 0 ok / blocked, 1 failed / not blocked, 2 administrator rights declined
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$silent = [bool]($args | Where-Object { $_ -match '^[/-]silent$' })
$action = ''
foreach ($a in $args) { if ($a -match '^[/-](apply|undo|status)$') { $action = $Matches[1] } }
$title = '屏蔽NVIDIA Broadcast更新 / Block NVIDIA Broadcast Update'

function Get-BlockStatus {
    $hostsFile = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
    $hostsOk = $false
    try { $hostsOk = [bool](Select-String -Path $hostsFile -Pattern '^\s*(127\.0\.0\.1|::1)\s+ota\.nvidia\.com' -Quiet) } catch { }
    $tasks = @()
    foreach ($n in 'BroadcastUpdateBlock-Guard', 'BroadcastUpdateBlock-LogonWatch') {
        $t = Get-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue
        if ($t) { $tasks += $n }
    }
    [pscustomobject]@{ Hosts = $hostsOk; Tasks = $tasks.Count }
}

function Invoke-Elevated([string]$script, [string[]]$extra) {
    $list = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + (Join-Path $here $script) + '"')) + $extra
    try {
        $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $list -Verb RunAs -Wait -PassThru
        return $p.ExitCode
    } catch { return 2 }
}

function Show-Msg([string]$text, [string]$buttons, [string]$icon) {
    Add-Type -AssemblyName System.Windows.Forms
    return [System.Windows.Forms.MessageBox]::Show($text, $title, $buttons, $icon)
}

function Invoke-Apply {
    if ($silent) { $env:INSTALL_FIRST_QUIET = '1' }
    $list = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + (Join-Path $here 'Deploy.ps1') + '"'))
    $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $list -Wait -PassThru
    return $p.ExitCode
}

function Invoke-Undo {
    $code = Invoke-Elevated 'Undo.ps1' @()
    if ($code -eq 0 -and -not $silent) { [void](Show-Msg "已解除屏蔽。`nThe block has been removed." 'OK' 'Information') }
    return $code
}

$st = Get-BlockStatus
switch ($action) {
    'status' {
        Write-Output ("hosts entry for ota.nvidia.com : " + $(if ($st.Hosts) { 'present' } else { 'missing' }))
        Write-Output ("guard tasks                    : $($st.Tasks) of 2")
        if ($st.Hosts) { exit 0 } else { exit 1 }
    }
    'apply' { exit (Invoke-Apply) }
    'undo'  { exit (Invoke-Undo) }
    default {
        $state = if ($st.Hosts) { '当前状态：已屏蔽 / Status: blocked' } else { '当前状态：未屏蔽 / Status: not blocked' }
        $msg = "$state`n`n是 Yes = 应用 / 重新应用屏蔽 (Apply / re-apply)`n否 No = 解除屏蔽 (Remove)`n取消 Cancel = 退出 (Exit)"
        $r = Show-Msg $msg 'YesNoCancel' 'Question'
        if ($r -eq 'Yes') { exit (Invoke-Apply) }
        if ($r -eq 'No') { exit (Invoke-Undo) }
        exit 0
    }
}
