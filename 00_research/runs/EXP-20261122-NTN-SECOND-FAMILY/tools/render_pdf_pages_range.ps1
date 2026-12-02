param([string]$Pdf,[string]$OutDir,[int]$First=1,[int]$Last=1,[int]$Width=2000)
# RENDER_PDF_PAGES -- rasterise every page of a PDF with the WINDOWS PDF
# API (Windows.Data.Pdf), so that the pages can be INSPECTED and not
# only checked for a file header.
#
# IT MUST RUN WITH -STA (the WinRT projection needs a single-threaded
# apartment).
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null=[Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
$null=[Windows.Data.Pdf.PdfDocument,Windows.Data.Pdf,ContentType=WindowsRuntime]
$null=[Windows.Storage.Streams.RandomAccessStream,Windows.Storage.Streams,ContentType=WindowsRuntime]
$mTask=([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'})[0]
$mAct=([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.FullName -eq 'Windows.Foundation.IAsyncAction'})[0]
if(-not (Test-Path $OutDir)){ New-Item -ItemType Directory -Path $OutDir | Out-Null }
$op=[Windows.Storage.StorageFile]::GetFileFromPathAsync($Pdf)
$t=$mTask.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null,@($op))
$t.Wait(-1) | Out-Null
$file=$t.Result
$op2=[Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)
$t2=$mTask.MakeGenericMethod([Windows.Data.Pdf.PdfDocument]).Invoke($null,@($op2))
$t2.Wait(-1) | Out-Null
$doc=$t2.Result
$base=[System.IO.Path]::GetFileNameWithoutExtension($Pdf)
$n=$doc.PageCount
if($First -lt 1){$First=1}
if($Last -gt $n){$Last=$n}
for($i=($First-1);$i -lt $Last;$i++){
    $page=$doc.GetPage($i)
    $out=Join-Path $OutDir ($base+'_p'+($i+1)+'.png')
    if(Test-Path $out){ Remove-Item $out -Force }
    # the output file must EXIST before it is opened by the WinRT API
    $fs=[System.IO.File]::Create($out); $fs.Close()
    $ofop=[Windows.Storage.StorageFile]::GetFileFromPathAsync($out)
    $tof=$mTask.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null,@($ofop))
    $tof.Wait(-1) | Out-Null
    $ofile=$tof.Result
    $sop=$ofile.OpenAsync([Windows.Storage.FileAccessMode]::ReadWrite)
    $ts=$mTask.MakeGenericMethod([Windows.Storage.Streams.IRandomAccessStream]).Invoke($null,@($sop))
    $ts.Wait(-1) | Out-Null
    $stream=$ts.Result
    $opts=New-Object Windows.Data.Pdf.PdfPageRenderOptions
    $opts.DestinationWidth=[uint32]$Width
    $act=$page.RenderToStreamAsync($stream,$opts)
    $ta=$mAct.Invoke($null,@($act))
    $ta.Wait(-1) | Out-Null
    $stream.Dispose()
    $page.Dispose()
}
Write-Output ("RENDERED " + $base + " pages=" + $n)
