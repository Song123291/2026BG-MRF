# 以管理员权限逐目录测量 C 盘占用，定位无法用普通权限看到的部分。
# 输出写入 D 盘，避免 C 盘满时写不进去。

$ErrorActionPreference = 'SilentlyContinue'
$out = '<TMP>\_fullscan.txt'

function Get-DirSizeMB([string]$p) {
    $s = (Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue |
          Measure-Object -Property Length -Sum).Sum
    if ($s) { return [int64]($s / 1MB) } else { return 0 }
}

$lines = @()
$lines += "=== C:\ 顶层目录测量 (MB) ==="
foreach ($d in (Get-ChildItem 'C:\' -Force -Directory -ErrorAction SilentlyContinue)) {
    $t0 = Get-Date
    $mb = Get-DirSizeMB $d.FullName
    $lines += ('{0,10} MB  {1}   [{2:N0}s]' -f $mb, $d.Name, ((Get-Date) - $t0).TotalSeconds)
}

$lines += ""
$lines += "=== C:\Users 下各配置目录 (MB) ==="
foreach ($d in (Get-ChildItem 'C:\Users' -Force -Directory -ErrorAction SilentlyContinue)) {
    $mb = Get-DirSizeMB $d.FullName
    if ($mb -gt 0) { $lines += ('{0,10} MB  {1}' -f $mb, $d.Name) }
}

$lines += ""
$lines += "=== <USER> 下一级目录 (MB) ==="
foreach ($d in (Get-ChildItem '<USER>' -Force -Directory -ErrorAction SilentlyContinue)) {
    $mb = Get-DirSizeMB $d.FullName
    if ($mb -gt 50) { $lines += ('{0,10} MB  {1}' -f $mb, $d.Name) }
}

$lines += ""
$lines += "=== 根目录文件 ==="
foreach ($f in (Get-ChildItem 'C:\' -Force -File -ErrorAction SilentlyContinue)) {
    $lines += ('{0,10} MB  {1}' -f [int64]($f.Length / 1MB), $f.Name)
}

$drive = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$lines += ''
$lines += ('C: 容量={0} MB  可用={1} MB' -f [int64]($drive.Size/1MB), [int64]($drive.FreeSpace/1MB))

$lines | Set-Content -LiteralPath $out -Encoding UTF8
"SCAN_DONE"
