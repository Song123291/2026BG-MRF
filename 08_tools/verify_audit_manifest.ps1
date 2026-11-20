# Verify the takeover audit manifest against the migrated tree.
# The manifest records ABSOLUTE paths under the old C: location; this rewrites
# them onto the current D: root and reconciles size + SHA-256.
# READ-ONLY. ASCII-only (see note in verify_migration_sha.ps1 about GBK/BOM).
$ErrorActionPreference = 'Stop'
$miss = 0; $ok = 0; $bad = 0
$badList = New-Object System.Collections.ArrayList

$root = '<WORKTREE>\' + [char]0x9879 + [char]0x76EE + [char]0x8FC1 + [char]0x79FB
$csv  = Join-Path $root 'audit\TAKEOVER_20261010\AUDIT_MANIFEST_SHA256.csv'
$oldPrefix = '<USER>\Desktop\<WORKTREE>'

$rows = @(Import-Csv -LiteralPath $csv)
"MANIFEST ROWS = $($rows.Count)"

foreach ($r in $rows) {
    $ap = $r.absolute_path
    if (-not $ap.StartsWith($oldPrefix)) {
        $bad++; $badList.Add("OUT-OF-SCOPE: $ap") | Out-Null; continue
    }
    $rel = $ap.Substring($oldPrefix.Length).TrimStart('\')
    $p   = Join-Path $root $rel
    if (-not (Test-Path -LiteralPath $p)) {
        $miss++; $badList.Add("MISSING: $rel") | Out-Null; continue
    }
    $gotSize = (Get-Item -LiteralPath $p).Length
    $gotHash = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
    if (($gotSize -ne [int64]$r.bytes) -or ($gotHash -ne $r.sha256.ToLower())) {
        $bad++
        $badList.Add(("MISMATCH {0}`n     want bytes={1} sha={2}`n     got  bytes={3} sha={4}" -f `
                      $rel, $r.bytes, $r.sha256, $gotSize, $gotHash)) | Out-Null
    } else { $ok++ }
}

""
if ($badList.Count -gt 0) { "=== ANOMALIES ==="; $badList | ForEach-Object { $_ }; "" }
"TOTAL $($rows.Count) | MATCH $ok | MISSING $miss | MISMATCH $bad"