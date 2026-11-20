# SETUP_NTN_CURVE.PS1 -- CREATE THE EXTENDED-SNR-CURVE ROUND DIRECTORY.
#
# The steps are the ones given by the researcher. ONE DEVIATION, AND IT IS
# NOT COSMETIC: the Get-Content call reads with -Encoding utf8. Without it,
# Windows PowerShell 5.1 decodes a UTF-8 file with the ANSI code page,
# and the Chinese text of card.md would come back as mojibake and be
# written back (as UTF-8) doubled-encoded -- i.e. the card would be
# corrupted by the copy itself.
#
# Nothing here overwrites anything: the target directory must not exist.

$ErrorActionPreference = 'Stop'

Write-Output ("the_powershell = " + $PSVersionTable.PSVersion.ToString())

$Base  = '<WORKTREE>\research\runs\EXP-20261120-NTN-SIX-ARM'
$Curve = '<WORKTREE>\research\runs\EXP-20261120-NTN-SIX-ARM-CURVE'

if (Test-Path -LiteralPath $Curve) {
    throw "目标目录已存在，避免覆盖：$Curve"
}

New-Item -ItemType Directory -Force -Path `
    "$Curve\logs","$Curve\results","$Curve\report" | Out-Null

Copy-Item "$Base\card.md"             "$Curve\card.md"
Copy-Item "$Base\config_snapshot.yaml" "$Curve\config_snapshot.yaml"
Copy-Item "$Base\source_sha256.csv"    "$Curve\source_sha256.csv"

foreach ($f in @("$Curve\card.md","$Curve\config_snapshot.yaml")) {
    $s = Get-Content -LiteralPath $f -Raw -Encoding utf8
    $s = $s.Replace(
        'EXP-20261120-NTN-SIX-ARM',
        'EXP-20261120-NTN-SIX-ARM-CURVE'
    )
    $s = $s.Replace('0:10:20 dB','0:5:30 dB')
    $s = $s.Replace('{0, 10, 20}','{0, 5, 10, 15, 20, 25, 30}')
    $s = $s.Replace('40 信道 × 3 SNR × 6 臂 = **720 槽位**',
                    '40 信道 × 7 SNR × 6 臂 = **1680 槽位**')
    $s = $s.Replace('| 当前状态 | **VERIFIED** |',
                    '| 当前状态 | **PLANNED** |')
    Set-Content -LiteralPath $f -Value $s -Encoding utf8
}

Write-Output ("the_created = " + $Curve)
Get-ChildItem -LiteralPath $Curve | ForEach-Object { Write-Output ("  " + $_.Name) }
