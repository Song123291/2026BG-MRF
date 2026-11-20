# 将已清空的 <USER>\Desktop\<WORKTREE> 替换为指向 <WORKTREE>\项目迁移 的目录联接。
# 用途：让项目中 1358 个文件里硬编码的 80,074 处 C 盘绝对路径继续可用，同时数据实体存放在 D 盘。
#
# 本脚本可重复运行（幂等）：若联接已存在则直接报告并退出。
#
# 运行前提：所有命令行窗口 / 资源管理器窗口都必须已离开项目目录。
#          否则 Windows 会以"正被另一进程使用"拒绝删除源目录。
#
# 编码要求：本文件必须保存为 UTF-8 with BOM。
#          PowerShell 5.1 在缺少 BOM 时会按 GBK(936) 解码中文注释，从而抛出解析错误。

$ErrorActionPreference = 'Stop'

# 用 Unicode 码点拼接目标路径，避免中文目录名经由 shell 传参时被编码破坏成乱码
$dst   = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$src   = '<USER>\Desktop\<WORKTREE>'
$stale = '<USER>\Desktop\<WORKTREE>_MIGRATED_SRC'

if (-not (Test-Path -LiteralPath $dst)) { throw "目标目录不存在：$dst" }

if (Test-Path -LiteralPath $src) {
    $item = Get-Item -LiteralPath $src -Force

    # 已经是联接，说明迁移已完成
    if ($item.LinkType -eq 'Junction') {
        "已经完成：$src 已是联接 -> $($item.Target)"
        exit 0
    }

    $leftover = @(Get-ChildItem -LiteralPath $src -Force)
    if ($leftover.Count -gt 0) {
        throw "$src 仍残留 $($leftover.Count) 个项目，请先清空后再执行。"
    }

    # 目录为空但可能仍被占用，失败时直接抛出可读的中文错误
    Remove-Item -LiteralPath $src -Force
}

if (Test-Path -LiteralPath $stale) { throw "仍存在未清理的旧副本：$stale" }

New-Item -ItemType Junction -Path $src -Target $dst | Out-Null

# 回读校验：确认联接类型正确，且经由联接能看到全部文件
$j     = Get-Item -LiteralPath $src -Force
$files = @(Get-ChildItem -LiteralPath $src -Recurse -File -Force)

"成功：$($j.LinkType) -> $($j.Target)"
"经联接可见的文件数：$($files.Count)（应为 9016）"
