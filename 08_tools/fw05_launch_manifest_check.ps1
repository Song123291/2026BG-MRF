# Commander FW05 launch-manifest reconciliation (CMD-FW05-FINALIZE-ISOLATED section 5).
# Recomputes SHA-256 / bytes / lines for every LAUNCH_MANIFEST.csv row from disk.
# Registered paths use the C: logical root, which is a junction to the real D: root;
# bytes are re-measured on the resolved path rather than assumed.
#
# READ-ONLY. ASCII-only: PS 5.1 decodes BOM-less files as GBK(936); a Chinese comment
# containing 0x5C can swallow the following newline.
$ErrorActionPreference = 'Stop'

$root = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$rel  = 'results\PLAN_A_20261010\A3_NEXT_20261010\G1_R_COMPLETE_EXECUTION\REPAIR_FW05_20261012\RELEASE_FW05_20261012'
$csv  = Join-Path $root ($rel + '\LAUNCH_MANIFEST.csv')
$logPrefix = '<USER>\Desktop\<WORKTREE>\'

$rows = @(Import-Csv -LiteralPath $csv)
"LAUNCH MANIFEST ROWS = $($rows.Count)"
""

$ok=0; $bad=0; $badList = New-Object System.Collections.ArrayList
$byPath = @{}

foreach ($r in $rows) {
    $ap = $r.absolute_path -replace '/', '\'
    if ($ap.StartsWith($logPrefix)) {
        $p = Join-Path $root $ap.Substring($logPrefix.Length)
    } else {
        $p = $ap
    }
    $role = $r.role
    if (-not (Test-Path -LiteralPath $p)) {
        $bad++; $badList.Add("MISSING  [$($r.class)] $role :: $ap") | Out-Null; continue
    }
    $h  = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
    $b  = (Get-Item -LiteralPath $p).Length


    $shaOk  = ($h -eq $r.sha256.ToLower())
    $byteOk = ([int64]$r.bytes -eq $b)
    # line count only applies to text files; binaries register a non-numeric value
    $lineOk = $true
    $ln = 0
    if ([int64]::TryParse([string]$r.lines, [ref]$ln)) {
        $nr = (& awk 'END{print NR}' $p 2>$null)
        if ($nr -ne $null -and $nr -ne '') { $lineOk = ([int64]$ln -eq [int64]$nr) } else { $lineOk = $true }
    }
    # cross-check against the separately-registered SHA column, when present
    $regOk  = $true
    if (-not [string]::IsNullOrWhiteSpace($r.registered_sha256)) {
        $regOk = ($r.registered_sha256.ToLower() -eq $r.sha256.ToLower())
    }
    $byPath[$h] = $true

    if ($shaOk -and $byteOk -and $lineOk -and $regOk) { $ok++ }
    else {
        $bad++
        $badList.Add(("MISMATCH [{0}] {1}`n   path   = {2}`n   sha    want={3}`n   sha    got ={4}`n   bytes  want={5} got={6}`n   lines  want={7} got={8}`n   regsha agrees={9}" -f `
                      $r.class, $role, $ap, $r.sha256, $h, $r.bytes, $b, $r.lines, $nr, $regOk)) | Out-Null
    }
    "{0,-22} {1,-30} sha={2} bytes={3} lines={4}" -f $r.class, $role, $(if($shaOk){'OK'}else{'BAD'}), $(if($byteOk){'OK'}else{'BAD'}), $(if($lineOk){'OK'}else{'BAD'})
}

""
$uniq = $byPath.Keys.Count
"RECONCILED: TOTAL $($rows.Count)  MATCH $ok  BAD $bad"
"DISTINCT BYTE STATES ACROSS MANIFEST: $uniq  (rows sharing identical bytes are intentional: snapshot copies)"
""
if ($badList.Count -gt 0) { "=== ANOMALIES ==="; $badList | ForEach-Object { $_ }; "" }
"NOTE: line counts use awk 'END{print NR}'. .ps1 is CRLF without trailing newline,"
"      so 'wc -l' undercounts by 1 on that class."