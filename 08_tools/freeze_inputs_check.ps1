# Commander freeze verification for CMD-G1R-CLOSE-CONTINUE / CMD-PLAN-A-NEXT.
# G1RC_FROZEN_INPUTS.csv is a MULTI-SECTION CSV: a '#' comment preamble, then
# several blocks each repeating the header row. This parses it properly instead
# of trusting Import-Csv, and never hand-transcribes a hash.
#
# READ-ONLY. ASCII-only: PS 5.1 decodes BOM-less files as GBK(936) and a Chinese
# comment containing 0x5C can swallow the following newline.
$ErrorActionPreference = 'Stop'

$root = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$exec = Join-Path $root 'results\PLAN_A_20261010\A3_NEXT_20261010\G1_R_COMPLETE_EXECUTION'
$a4   = Join-Path $root 'experiments\PLAN_A_20261010\A3_NEXT_20261010\A4_RUN'
$csv  = Join-Path $exec 'G1RC_FROZEN_INPUTS.csv'

$locate = [ordered]@{
 'a4_g1_runner.m'                           = $a4
 'a4_g1_framework_selftest.m'               = $a4
 'a4_fw_framework_test_launcher_20261011.m' = $a4
 'a4_watchdog.ps1'                          = $a4
 'G1R_ATTEMPT_CONFIG.ps1'                   = (Join-Path $exec 'SUPERVISOR')
 'RUN_ATTEMPT_SUPERVISOR.ps1'               = (Join-Path $exec 'SUPERVISOR')
 'ISSUE_ATTEMPT.ps1'                        = (Join-Path $exec 'FW_ATTEMPT_01')
 'G1R_PAIR_ENTRY_SCRIPT.m'                  = (Join-Path $exec 'REAL_PAIR_01')
}

$lines = Get-Content -LiteralPath $csv | Where-Object { $_ -notmatch '^\s*#' -and $_.Trim() -ne '' }
$header = $null
$recs = New-Object System.Collections.ArrayList
foreach ($ln in $lines) {
    $f = $ln.Split(',')
    if ($f[0].Trim() -eq 'file') { $header = $f; continue }
    if ($null -eq $header) { continue }
    if ($f.Count -lt 8) { continue }
    $recs.Add($ln) | Out-Null
}
"PARSED RECORDS = $($recs.Count);  LOCATED KEYS = $($locate.Count)"
""

$ok=0; $bad=0; $skip=0; $badList = New-Object System.Collections.ArrayList
$seen = @{}

foreach ($ln in $recs) {
    $parts = $ln -split ',(?=(?:[^"]*"[^"]*")*[^"]*$)'
    $k = $parts[0].Trim().Trim('"')
    if (-not $locate.Contains($k)) { $skip++; continue }

    $afterSha   = $parts[3].Trim().Trim('"').ToLower()
    $afterBytes = $parts[5].Trim().Trim('"')
    $afterLines = $parts[7].Trim().Trim('"')

    $p = Join-Path $locate[$k] $k
    if (-not (Test-Path -LiteralPath $p)) { $bad++; $badList.Add("MISSING: $k") | Out-Null; continue }

    $h  = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
    $b  = (Get-Item -LiteralPath $p).Length
    $nr = (& awk 'END{print NR}' $p 2>$null)

    $shaOk  = ($h  -eq $afterSha)
    $byteOk = ([int64]$afterBytes -eq $b)
    $lineOk = ([int64]$afterLines -eq [int64]$nr)

    $seen[$k] = $true
    if ($shaOk -and $byteOk -and $lineOk) { $ok++ }
    else {
        $bad++
        $badList.Add(("MISMATCH {0}`n   sha  want={1}`n   sha  got ={2}`n   bytes want={3} got={4}`n   lines want={5} got={6}" -f `
                      $k, $afterSha, $h, $afterBytes, $b, $afterLines, $nr)) | Out-Null
    }
    "{0,-40} sha={1} bytes={2} lines={3}" -f $k, $(if($shaOk){'OK'}else{'BAD'}), $(if($byteOk){'OK'}else{'BAD'}), $(if($lineOk){'OK'}else{'BAD'})
}

""
foreach ($k in $locate.Keys) {
    if (-not $seen.ContainsKey($k)) { $badList.Add("NOT FOUND IN CSV: $k") | Out-Null; $bad++ }
}
if ($badList.Count -gt 0) { "=== ANOMALIES ==="; $badList | ForEach-Object { $_ }; "" }
"FROZEN INPUTS: TOTAL $($locate.Count) MATCH $ok BAD $bad  (csv records not mapped to a live file: $skip)"
""
"NOTE: .ps1 files are CRLF with NO trailing newline, so 'wc -l' undercounts by 1."
"      This check uses awk 'END{print NR}', per DOC_CORRECTIONS.md section 0."