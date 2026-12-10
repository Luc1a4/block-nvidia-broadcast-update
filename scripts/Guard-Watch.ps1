# Logon watch for the NVIDIA Broadcast update popup. Runs as the signed-in user (no admin).
# Does not touch the hosts file or firewall; that is done by C:\ProgramData\GB-Guards\BroadcastGuard.ps1
[CmdletBinding()]
param([int]$WatchSeconds = 180)
$ErrorActionPreference = 'Stop'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class BubClose {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr lp);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc cb, IntPtr lp);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr hWnd, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
  public const uint WM_CLOSE = 0x0010;
  public static string TextOf(IntPtr h) {
    int len = GetWindowTextLength(h);
    if (len <= 0) return "";
    var sb = new StringBuilder(len + 1);
    GetWindowText(h, sb, sb.Capacity);
    return sb.ToString();
  }
}
"@
function Close-BroadcastUpdateWindows {
    $uiPids = @(Get-Process -Name 'NVIDIA Broadcast UI' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
    if (-not $uiPids) { return 0 }
    $script:closed = 0
    $uiSet = @{}
    foreach ($id in $uiPids) { $uiSet[[uint32]$id] = $true }
    [void][BubClose]::EnumWindows({
        param($h, $l)
        [uint32]$procId = 0
        [void][BubClose]::GetWindowThreadProcessId($h, [ref]$procId)
        if (-not $uiSet.ContainsKey($procId)) { return $true }
        if (-not [BubClose]::IsWindowVisible($h)) { return $true }
        $title = [BubClose]::TextOf($h)
        $child = New-Object System.Text.StringBuilder
        [void][BubClose]::EnumChildWindows($h, {
            param($ch, $lp)
            $t = [BubClose]::TextOf($ch)
            if ($t) { [void]$child.AppendLine($t) }
            return $true
        }, [IntPtr]::Zero)
        $blob = ($title + "`n" + $child.ToString())
        if ($blob -match '(?i)update available|new version of NVIDIA Broadcast|Would you like to update|Available update: NVIDIA Broadcast|有可用的更新|有新版本') {
            [void][BubClose]::PostMessage($h, [BubClose]::WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero)
            $script:closed++
        }
        return $true
    }, [IntPtr]::Zero)
    return $script:closed
}
$deadline = (Get-Date).AddSeconds($WatchSeconds)
while ((Get-Date) -lt $deadline) {
    Close-BroadcastUpdateWindows | Out-Null
    Start-Sleep -Seconds 2
}