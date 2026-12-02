param(
    [Parameter(Mandatory=$true)][string]$Pdf,
    [Parameter(Mandatory=$true)][int]$First,
    [Parameter(Mandatory=$true)][int]$Last,
    [Parameter(Mandatory=$true)][string]$OutDir,
    [double]$Scale = 2.0
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime

$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType=WindowsRuntime]
$null = [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType=WindowsRuntime]
$null = [Windows.Storage.Streams.RandomAccessStream, Windows.Storage.Streams, ContentType=WindowsRuntime]

# Await helper for IAsyncOperation<T>
$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]

function Await($op, $type) {
    $task = $asTaskGeneric.MakeGenericMethod($type).Invoke($null, @($op))
    $task.Wait(600000) | Out-Null
    return $task.Result
}

function AwaitAction($op) {
    $m = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
        $_.GetParameters()[0].ParameterType.FullName -eq 'Windows.Foundation.IAsyncAction' })[0]
    $task = $m.Invoke($null, @($op))
    $task.Wait(600000) | Out-Null
}

if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync((Resolve-Path $Pdf).Path)) ([Windows.Storage.StorageFile])
$doc  = Await ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)) ([Windows.Data.Pdf.PdfDocument])

Write-Output ("PDF page count = " + $doc.PageCount)

for ($i = $First; $i -le $Last; $i++) {
    if ($i -lt 1 -or $i -gt $doc.PageCount) { continue }
    $page = $doc.GetPage([uint32]($i - 1))
    $out = Join-Path $OutDir ("p{0:d4}.png" -f $i)
    # the renderer will not create the file: it must already exist
    if (-not (Test-Path $out)) {
        [System.IO.File]::WriteAllBytes($out, @())
    }
    $fs = [System.IO.File]::Open($out, [System.IO.FileMode]::Create, [System.IO.FileAccess]::ReadWrite)
    $ras = [System.IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($fs)
    $opts = New-Object Windows.Data.Pdf.PdfPageRenderOptions
    $opts.DestinationWidth = [uint32]([math]::Round($page.Size.Width * $Scale))
    AwaitAction ($page.RenderToStreamAsync($ras, $opts))
    $ras.FlushAsync() | Out-Null
    $fs.Close()
    Write-Output ("rendered " + $out)
    # PdfPage has no Close in this WinRT projection
}
