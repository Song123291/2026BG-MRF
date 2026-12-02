param(
  [Parameter(Mandatory=$true)][string]$File,
  [Parameter(Mandatory=$true)][string]$Old,
  [Parameter(Mandatory=$true)][string]$New,
  [int]$Expected = 1
)

# Exact-match, verified replacement in a text file. The comparison is
# line-ending agnostic (CRLF and LF are normalised for the search) and
# the file's original line-ending convention is restored on write, so a
# patch never changes the file's encoding style.

$path = (Resolve-Path $File).Path
$raw = [System.IO.File]::ReadAllText($path)
$crlf = $raw.Contains("`r`n")
$txt = $raw.Replace("`r`n", "`n")
$o = $Old.Replace("`r`n", "`n")
$n = $New.Replace("`r`n", "`n")

$count = 0
$idx = 0
while (($idx = $txt.IndexOf($o, $idx)) -ge 0) {
    $count++
    $idx = $idx + $o.Length
}
if ($count -ne $Expected) {
    Write-Output "FAIL: $File : pattern found $count time(s), expected $Expected"
    exit 1
}
$txt = $txt.Replace($o, $n)
if ($crlf) { $txt = $txt.Replace("`n", "`r`n") }
[System.IO.File]::WriteAllText($path, $txt)
Write-Output "OK: $File : $count replacement(s)"
