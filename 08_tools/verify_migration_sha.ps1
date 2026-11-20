# Migration integrity check: recompute SHA-256 for every file in the frozen
# contracts and reconcile against disk. READ-ONLY: writes nothing.
#
# NOTE: ASCII-only on purpose. PowerShell 5.1 decodes BOM-less files as GBK(936);
# Chinese comments in a BOM-less .ps1 can swallow the following line via 0x5C.
# The contracts are layered: SHA256_PKG (v1 base) -> SHA256_R2 (entry layer) ->
# SHA256_R3 (GAMP revision). Later layers override earlier ones per file key,
# so only the last layer mentioning a key is expected to match the current file.
$ErrorActionPreference = 'Stop'
$tot = 0; $ok = 0; $miss = 0; $bad = 0
$badList = New-Object System.Collections.ArrayList

$root = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$pkg  = Join-Path $root 'current_program_r2'

$order = @('runtime_contract.csv','runtime_contract_r2sha.csv','runtime_contract_gmdgamp_v1.csv')
$expect = @{}

foreach ($cf in $order) {
    $fp = Join-Path $root ('results\CODE_RUNTIME_R2\' + $cf)
    if (-not (Test-Path -LiteralPath $fp)) { "CONTRACT MISSING: $cf"; continue }
    $rows = @(Import-Csv -LiteralPath $fp)
    "READ $cf -> $($rows.Count) rows"
    foreach ($r in $rows) {
        if ($r.section -notlike 'SHA256_*') { continue }
        $key = $r.key; $want = $r.sha256
        if ([string]::IsNullOrWhiteSpace($key) -or [string]::IsNullOrWhiteSpace($want)) { continue }
        $expect[$key] = @{ want = $want; layer = $r.section }
    }
}
"EXPECTED ENTRIES = $($expect.Count)"

foreach ($key in ($expect.Keys | Sort-Object)) {
    $want  = $expect[$key].want
    $layer = $expect[$key].layer
    $tot++
    $p = Join-Path $pkg ($key -replace '/', '\')
    if (-not (Test-Path -LiteralPath $p)) {
        $miss++
        $badList.Add("MISSING  [$layer] $key") | Out-Null
        continue
    }
    $got = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
    if ($got -eq $want.ToLower()) { $ok++ }
    else {
        $bad++
        $badList.Add(("MISMATCH [$layer] {0}`n     want={1}`n     got ={2}" -f $key, $want, $got)) | Out-Null
    }
}

""
if ($badList.Count -gt 0) { "=== ANOMALIES ==="; $badList | ForEach-Object { $_ }; "" }
"TOTAL $tot | MATCH $ok | MISSING $miss | MISMATCH $bad"