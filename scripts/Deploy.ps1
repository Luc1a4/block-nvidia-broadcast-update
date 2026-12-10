<#
.SYNOPSIS
    屏蔽NVIDIA Broadcast更新 - Install First: applies the NVIDIA Broadcast update-popup block (hosts entry, firewall backup rules, boot and logon guard tasks).
.DESCRIPTION
    Self-elevates (one UAC prompt), idempotent. Writes install-result.txt into the program folder.
    No message box on success. A failure message box is shown only on failure, unless INSTALL_FIRST_QUIET=1.
    Exit codes: 0 ok, 1 failed, 2 administrator rights declined
#>
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $here
$resultFile = Join-Path $root 'install-result.txt'
$logonUser = "$env:USERDOMAIN\$env:USERNAME"
foreach ($a in $args) { if ($a -match '^/user:(.+)$') { $logonUser = $Matches[1] } }

function Write-Result([int]$Code, [string]$Text) {
    [IO.File]::WriteAllText($resultFile, $Text.Trim() + [Environment]::NewLine, (New-Object Text.UTF8Encoding $true))
    if ($Code -ne 0 -and -not $env:INSTALL_FIRST_QUIET) {
        try { Add-Type -AssemblyName System.Windows.Forms; [void][Windows.Forms.MessageBox]::Show($Text, 'Install First') } catch {}
    }
    exit $Code
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $list = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $MyInvocation.MyCommand.Path + '"'), ('"/user:' + $logonUser + '"'))
    try {
        $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $list -Verb RunAs -Wait -PassThru
        exit $p.ExitCode
    } catch {
        Write-Result 2 'FAIL: 需要管理员权限才能写入 hosts 和计划任务，已取消。 / Administrator rights are required (hosts file and scheduled tasks); cancelled.'
    }
}

try {
    $out = & (Join-Path $here 'Apply.ps1') -LogonUser $logonUser *>&1 | Out-String
    Write-Result 0 ("OK: 已屏蔽 NVIDIA Broadcast 的更新弹窗。 / The NVIDIA Broadcast update popup is now blocked.`r`n" + $out)
} catch {
    Write-Result 1 ('FAIL: ' + $_.Exception.Message)
}
