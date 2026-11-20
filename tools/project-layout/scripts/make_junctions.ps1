param([string]$Csv)

# Create the compatibility links listed in a UTF-8 CSV
# (columns: link, target, kind -- kind is "dir" or "file").
# A directory becomes a JUNCTION; a file becomes a HARD LINK, so the old
# absolute path still resolves to the very same bytes.
# ASCII-only on purpose: Windows PowerShell 5.1 decodes a BOM-less .ps1 as
# GBK, and a Chinese comment can swallow the following line.

$ErrorActionPreference = 'Continue'

if (-not (Test-Path -LiteralPath $Csv)) {
    Write-Host ("CSV_MISSING " + $Csv)
    exit 1
}

$rows = Import-Csv -LiteralPath $Csv -Encoding UTF8
$made = 0
$skipped = 0
$failed = 0

foreach ($r in $rows) {
    $link = $r.link
    $target = $r.target
    $kind = $r.kind
    if (Test-Path -LiteralPath $link) {
        Write-Host ("SKIP_EXISTS " + $link)
        $skipped = $skipped + 1
        continue
    }
    if (-not (Test-Path -LiteralPath $target)) {
        Write-Host ("FAIL_NO_TARGET " + $link + " -> " + $target)
        $failed = $failed + 1
        continue
    }
    $parent = Split-Path -Parent $link
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    try {
        if ($kind -eq 'file') {
            New-Item -ItemType HardLink -Path $link -Target $target | Out-Null
            Write-Host ("HARDLINK " + $link + " -> " + $target)
        } else {
            New-Item -ItemType Junction -Path $link -Target $target | Out-Null
            $item = Get-Item -LiteralPath $link -Force
            Write-Host ("JUNCTION " + $link + " -> " + $target + " type=" + $item.LinkType)
        }
        $made = $made + 1
    } catch {
        Write-Host ("FAIL " + $link + " : " + $_.Exception.Message)
        $failed = $failed + 1
    }
}

Write-Host ("SUMMARY made=" + $made + " skipped=" + $skipped + " failed=" + $failed)
