param([string]$pptx, [string]$outdir)
$ErrorActionPreference = "Stop"
if (-not (Test-Path $outdir)) { New-Item -ItemType Directory -Path $outdir | Out-Null }
$app = New-Object -ComObject KWPP.Application
$app.Visible = $true
$pres = $app.Presentations.Open($pptx, $true, $false, $false)
$i = 1
foreach ($s in $pres.Slides) {
  $s.Export((Join-Path $outdir ("slide{0:d2}.png" -f $i)), "PNG", 1600, 900)
  $i++
}
$pres.Close()
$app.Quit()
Write-Output "exported $($i-1)"
