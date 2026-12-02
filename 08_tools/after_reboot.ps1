# 重启后收尾脚本（C 盘清理 + 目录联接）
# 用法：以管理员身份运行 powershell -ExecutionPolicy Bypass -File "<WORKTREE>\after_reboot.ps1"
# 本文件必须保存为 UTF-8 with BOM，否则 PowerShell 5.1 会按 GBK(936) 解码中文注释而产生解析错误。

$ErrorActionPreference = 'Continue'

function Section($t) { "";  "=== $t ===" }

Section "1. 重启后 C 盘空间（重点看是否归还了那 ~105 GB）"
$d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
"容量: {0:N1} GB   可用: {1:N1} GB" -f ($d.Size/1GB), ($d.FreeSpace/1GB)
if ($d.FreeSpace -lt 20GB) {
    "  -> 空间仍然紧张，105 GB 未归还，'已删除但被进程持有句柄'的假设不成立，需重新排查。"
} else {
    "  -> 空间已明显恢复，句柄假设得到验证。"
}

Section "2. 建立目录联接（重启后终端标签页的锁应已释放）"
$dst = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$src = '<USER>\Desktop\<WORKTREE>'

if (-not (Test-Path -LiteralPath $dst)) {
    "  错误：目标目录不存在 $dst"
} else {
    if (Test-Path -LiteralPath $src) {
        $i = Get-Item -LiteralPath $src -Force
        if ($i.LinkType -eq 'Junction') {
            "  联接已存在 -> $($i.Target)"
        } elseif (@(Get-ChildItem -LiteralPath $src -Force).Count -eq 0) {
            Remove-Item -LiteralPath $src -Force -ErrorAction SilentlyContinue
            if (-not (Test-Path -LiteralPath $src)) {
                New-Item -ItemType Junction -Path $src -Target $dst | Out-Null
                "  联接已创建"
            } else {
                "  仍无法删除源目录（被占用）——请关闭所有在项目目录内的终端与资源管理器窗口后重跑本脚本"
            }
        } else {
            "  源目录非空，未处理"
        }
    } else {
        New-Item -ItemType Junction -Path $src -Target $dst | Out-Null
        "  联接已创建"
    }

    if (Test-Path -LiteralPath $src) {
        $j = Get-Item -LiteralPath $src -Force
        "  LinkType = $($j.LinkType)"
        "  Target   = $($j.Target)"
        $n = @(Get-ChildItem -LiteralPath $src -Recurse -File -Force -ErrorAction SilentlyContinue).Count
        "  经联接可见文件数 = $n （应为 9016）"
    }
}

Section "3. 重新执行 DISM 组件清理（上次因 C 盘 0 空间而失败，错误:1）"
"  注意：上次用了 /ResetBase，已安装的更新将无法卸载。"
"  如需保留更新可卸载能力，请把下方 /ResetBase 去掉后重跑。"
& dism.exe /Online /Cleanup-Image /StartComponentCleanup /ResetBase
"  DISM 退出码 = $LASTEXITCODE （0 = 成功）"

Section "4. 结果复查"
$d2 = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
"DISM 清理后可用: {0:N1} GB" -f ($d2.FreeSpace/1GB)
"完成。"
