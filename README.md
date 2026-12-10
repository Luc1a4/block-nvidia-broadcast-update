# 屏蔽NVIDIA Broadcast更新 / Block NVIDIA Broadcast Update

> 屏蔽低版本 NVIDIA Broadcast 开机时的更新弹窗：把更新检查的域名 `ota.nvidia.com` 写入 hosts 屏蔽，附带防火墙备用规则；开机自动恢复屏蔽，登录后若弹窗仍出现会自动关闭。
>
> Blocks the update popup that older versions of NVIDIA Broadcast show at startup: the update-check domain `ota.nvidia.com` is blocked through the hosts file, with firewall backup rules; the block is restored at boot, and a popup that still appears after logon is closed automatically.

> [!WARNING]
> 仅限个人学习、研究和个人使用。使用前请阅读 [免责声明](DISCLAIMER.md)。
> For personal study, research and personal use only. Please read the [Disclaimer](DISCLAIMER.md) first.

## 功能 / Features

- hosts 屏蔽：把 `ota.nvidia.com` 指向 `127.0.0.1` 和 `::1`，更新检查拿不到更新信息，开机不再弹窗；只屏蔽这一个域名 / points `ota.nvidia.com` to `127.0.0.1` and `::1`, so the update check gets no update information; only this one domain is blocked
- 防火墙备用规则：为 `NVIDIA Broadcast UI.exe` 和 `NvBroadcastInstallerOTAUtility.exe` 添加出站阻止规则（仅在 Windows 防火墙开启时生效）/ outbound block rules for the two Broadcast update programs, effective only while Windows Firewall is on
- 开机自动恢复：开机时以 SYSTEM 身份的计划任务检查并恢复 hosts 条目和防火墙规则 / a SYSTEM scheduled task restores the hosts entries and firewall rules at every boot
- 登录后弹窗看护：登录后 3 分钟内，若更新弹窗仍出现则自动关闭（以当前用户运行，无窗口）/ for 3 minutes after logon, a popup that still appears is closed automatically (runs as the signed-in user, no window)
- NVIDIA Broadcast 本身、它的效果和自启动任务保持不变 / NVIDIA Broadcast itself, its effects and its autostart task are left untouched

## 运行环境 / Requirements

- Windows 10 / 11，系统自带 Windows PowerShell 5.1（无需额外安装）/ built-in Windows PowerShell 5.1, no extra installs
- 管理员权限（安装时弹出一次 UAC 提示）/ administrator rights (one UAC prompt during install)
- 已安装 NVIDIA Broadcast（未安装时 hosts 屏蔽仍会写入，防火墙规则在检测到程序后才添加）/ NVIDIA Broadcast installed (without it the hosts block is still written; the firewall rules are added once the programs are found)

## 安装 / Installation

[下载完整压缩包 / Download the complete zip](https://github.com/Luc1a4/block-nvidia-broadcast-update/releases/latest/download/block-nvidia-broadcast-update_v1.0.0.zip)

1. 把压缩包解压到一个固定文件夹（或克隆本仓库），之后不要移动；登录后的弹窗看护会从这个文件夹运行，移动后在新位置重新运行安装。/ Extract the zip into a fixed folder (or clone this repository); do not move it afterwards. The logon popup watch runs from this folder, so re-run the installer from the new location if you move it.
2. 双击 `Install First.bat`，在 UAC 提示里点“是”：写入 hosts 屏蔽、防火墙备用规则，并注册开机和登录的守护任务；全自动，可重复运行，结果写在 `install-result.txt`，成功时不弹提示框。/ Double-click `Install First.bat` and accept the UAC prompt: writes the hosts block and firewall backup rules and registers the boot and logon guard tasks; fully automatic and safe to re-run; the result is written to `install-result.txt`, and no message box appears on success.

### 静默安装 / 命令行 (Silent install / CLI)

无人值守运行安装（不弹出窗口；需要以管理员身份运行，这样不会出现 UAC 提示），退出码 `0` 表示成功 / Unattended install without a window (run it from an elevated shell so no UAC prompt appears); exit code `0` means success:

```powershell
$p = Start-Process -FilePath $env:ComSpec -ArgumentList '/c','"Install First.bat"' -WorkingDirectory (Get-Location) -WindowStyle Hidden -Wait -PassThru
$p.ExitCode
Get-Content -Encoding UTF8 .\install-result.txt
```

设置环境变量 `INSTALL_FIRST_QUIET=1` 时，安装失败也不弹提示框。/ With `INSTALL_FIRST_QUIET=1`, no error popup is shown if the install fails.

查看当前状态 / Show current status：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Launcher.ps1 /status
```

## 使用 / Usage

- 安装后开机自动恢复屏蔽，无需操作。/ After install, the block is restored automatically at boot; nothing to do.
- 启动程序与项目同名 / Launcher：双击 `屏蔽NVIDIA Broadcast更新.bat`，在窗口里选择：是 = 应用或重新应用屏蔽，否 = 解除屏蔽，取消 = 退出。/ Double-click `屏蔽NVIDIA Broadcast更新.bat` and choose Yes = apply or re-apply the block, No = remove it, Cancel = exit.

| 参数 / Argument | 作用 / Effect |
|---|---|
| `/apply` | 应用屏蔽（等同 `Install First.bat`）/ apply the block (same as `Install First.bat`) |
| `/undo` | 解除屏蔽：删除 hosts 条目、防火墙规则、两个计划任务和 `C:\ProgramData\GB-Guards` / remove hosts entries, firewall rules, both scheduled tasks and `C:\ProgramData\GB-Guards` |
| `/status` | 显示当前状态 / print the current status |
| `/silent` | 失败时也不弹出提示框 / no message box even on failure |

## 目录结构 / Project structure

```text
.
├── Install First.bat               一键安装（应用屏蔽）/ one-click installer (applies the block)
├── 屏蔽NVIDIA Broadcast更新.bat    启动程序 / launcher
├── scripts/
│   ├── Deploy.ps1                   Install First 的安装脚本 / install script used by Install First
│   ├── Apply.ps1                    写入 hosts、防火墙规则和计划任务 / writes hosts, firewall rules and tasks
│   ├── BroadcastGuard.ps1           开机任务执行的特权脚本 / privileged script run by the boot task
│   ├── Guard-Watch.ps1              登录后的弹窗看护 / popup watch after logon
│   ├── Watch.vbs                    无窗口启动 Guard-Watch.ps1 / starts Guard-Watch.ps1 without a window
│   ├── Launcher.ps1                 启动程序的逻辑 / launcher logic
│   └── Undo.ps1                     解除屏蔽 / removes the block
└── README.md  LICENSE  DISCLAIMER.md  THIRD_PARTY.md
```

## 免责声明 / Disclaimer

本项目仅供个人学习、研究和个人使用，不得用于商业用途或任何违法用途。

- 本项目按“原样”提供，不提供任何明示或默示的担保，包括但不限于适销性、特定用途适用性和不侵权的担保。
- 本项目会修改系统 hosts 文件、Windows 防火墙规则和计划任务。使用者自行承担使用本项目产生的一切后果和风险（包括系统设置异常、软件无法获得更新、账号或服务受限等），作者和贡献者不承担任何责任。
- 屏蔽更新检查后，NVIDIA Broadcast 将不再收到官方更新（包括安全修复），请自行关注并手动更新。
- 使用者应遵守所在地的法律法规，以及本项目涉及的第三方软件、网站、设备和服务的使用条款。
- 本项目与文中提到的任何公司、产品或服务均无关联，也未获得其认可；相关商标归各自所有者所有。
- 下载、复制、运行或修改本项目，即表示你已阅读并同意本声明。

This project is for personal study, research and personal use only. It must not be used commercially or for any unlawful purpose.

- The project is provided "AS IS", without warranty of any kind, express or implied, including but not limited to merchantability, fitness for a particular purpose and non-infringement.
- The project changes the system hosts file, Windows Firewall rules and scheduled tasks. You use it entirely at your own risk (including unexpected system settings, missing software updates, or restrictions on accounts or services). The authors and contributors accept no liability.
- Once the update check is blocked, NVIDIA Broadcast no longer receives official updates (including security fixes). Keep track of new versions and update manually.
- You must comply with the laws where you live and with the terms of every third-party software, website, device and service this project touches.
- This project is not affiliated with or endorsed by any company, product or service it mentions; all trademarks belong to their owners.
- By downloading, copying, running or modifying this project you confirm that you have read and accept this disclaimer.

完整内容见 / Full text: [DISCLAIMER.md](DISCLAIMER.md)

## 第三方开源声明与致谢 / Third-party notices & acknowledgements

本项目只使用 Windows 自带的组件（Windows PowerShell 5.1、Windows 脚本宿主、任务计划程序、Windows 防火墙），不包含任何第三方源码。感谢 NVIDIA Broadcast；NVIDIA 和 NVIDIA Broadcast 是 NVIDIA Corporation 的商标，本项目与 NVIDIA 无关联。/ Built only on components that ship with Windows (Windows PowerShell 5.1, Windows Script Host, Task Scheduler, Windows Firewall); no third-party source code is included. Thanks to NVIDIA Broadcast; NVIDIA and NVIDIA Broadcast are trademarks of NVIDIA Corporation, and this project is not affiliated with NVIDIA.

详细清单、来源和许可证见 / Details, sources and licenses: [THIRD_PARTY.md](THIRD_PARTY.md)

## 许可证 / License

本项目自有代码以 [MIT License](LICENSE) 发布；第三方组件遵循各自的许可证。
The project's own code is released under the [MIT License](LICENSE); third-party components keep their own licenses.
