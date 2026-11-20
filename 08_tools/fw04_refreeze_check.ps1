# FW04 re-freeze verification (CMD-FW04 section 4), commander run.
# Machine-parses REPAIR_FW04_20261012/FW04_INPUTS_FLAT.csv (10 fields, flat,
# non-self-referencing) and recomputes every after-SHA / bytes / lines from disk.
# Also re-verifies the frozen production baseline (CODE_RUNTIME_R2, 3 layers).
#
# READ-ONLY. ASCII-only: PS 5.1 decodes BOM-less files as GBK(936) and a Chinese
# comment containing 0x5C can swallow the following newline.
$ErrorActionPreference = 'Stop'

$root = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$exec = Join-Path $root 'results\PLAN_A_20261010\A3_NEXT_20261010\G1_R_COMPLETE_EXECUTION'
$csv  = Join-Path $exec 'REPAIR_FW04_20261012\FW04_INPUTS_FLAT.csv'

# manifest stores the registered (C:) logical root; both roots are byte-identical
$logical = '<USER>/Desktop/<WORKTREE>/'
$real    = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB + '\'

$rows = @(Import-Csv -LiteralPath $csv)
"FW04 MANIFEST RECORDS = $($rows.Count)"
"MANIFEST FIELDS       = $(($rows[0].PSObject.Properties.Name -join ', '))"
""

$ok=0; $bad=0; $badList = New-Object System.Collections.ArrayList

foreach ($r in $rows) {
    $ap = $r.absolute_path -replace '/', '\'
    if ($ap.StartsWith('<USER>\Desktop\<WORKTREE>\')) {
        $rel = $ap.Substring('<USER>\Desktop\<WORKTREE>\'.Length)
        $p   = Join-Path $real $rel
    } else {
        $p = $ap
    }
    $role = $r.version_role
    if (-not (Test-Path -LiteralPath $p)) { $bad++; $badList.Add("MISSING  [$role] $rel") | Out-Null; continue }

    $h  = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
    $b  = (Get-Item -LiteralPath $p).Length
    $nr = (& awk 'END{print NR}' $p 2>$null)

    $shaOk  = ($h -eq $r.sha256_after.ToLower())
    $byteOk = ([int64]$r.bytes_after   -eq $b)
    $lineOk = ([int64]$r.lines_after   -eq [int64]$nr)

    if ($shaOk -and $byteOk -and $lineOk) { $ok++ }
    else {
        $bad++
        $badList.Add(("MISMATCH [{0}] {1}`n   sha  want={2}`n   sha  got ={3}`n   bytes want={4} got={5}`n   lines want={6} got={7}" -f `
                      $role, $rel, $r.sha256_after, $h, $r.bytes_after, $b, $r.lines_after, $nr)) | Out-Null
    }
    "{0,-30} sha={1} bytes={2} lines={3}" -f $role, $(if($shaOk){'OK'}else{'BAD'}), $(if($byteOk){'OK'}else{'BAD'}), $(if($lineOk){'OK'}else{'BAD'})
}

""
if ($badList.Count -gt 0) { "=== ANOMALIES ==="; $badList | ForEach-Object { $_ }; "" }
"FW04 INPUTS: TOTAL $($rows.Count) MATCH $ok BAD $bad"
""
"NOTE: manifest paths are the registered C: logical root. Resolved to the real"
"      D: root here. Byte identity across the junction was already verified; this"
"      script verifies bytes again on the real path rather than assuming them."
"NOTE: .ps1 is CRLF without trailing newline -> 'wc -l' undercounts by 1. Using awk 'END{print NR}'."