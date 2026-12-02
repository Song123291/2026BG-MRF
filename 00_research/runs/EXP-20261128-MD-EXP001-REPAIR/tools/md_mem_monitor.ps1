<#
    md_mem_monitor.ps1 -- the EXTERNAL memory monitor of the repair round
    EXP-20261128-MD-EXP001-REPAIR.

    It launches MATLAB TWICE and samples the process tree while it runs:
      phase 'baseline' : an EMPTY MATLAB process (the interpreter, the JVM,
                          the licence machinery) -- this is the floor this
                          ENVIRONMENT imposes, independent of the round's
                          data;
      phase 'run'       : the round's own entry point, launched with
                          -singleCompThread.

    WHY AN EXTERNAL MONITOR: a MATLAB process cannot report its own peak
    working set (it can report its current one, which is not the peak, and
    it cannot see the process-level private bytes).  The plan requires the
    PROCESS working set and private bytes to be sampled from launch to exit.

    THE THREE FIGURES ARE REPORTED SEPARATELY AND NEVER SUBSTITUTE FOR ONE
    ANOTHER: (a) the process peak working set, (b) the process peak private
    bytes, (c) MATLAB's own report of its data structures (written by
    md_run_all into results/run_environment.csv).  The delta over the
    baseline is ALSO reported, but it is a DIAGNOSTIC and it is not what the
    300 MB gate is judged on.

    Output:
      <RoundRoot>\logs\mem_samples.csv   phase, t_s, working_set_bytes, private_bytes_bytes
      <RoundRoot>\logs\mem_summary.csv   phase, metric, value
#>
param(
    [Parameter(Mandatory = $true)][string]$MatlabExe,
    [Parameter(Mandatory = $true)][string]$RoundRoot,
    [int]$PollMs = 500,
    [string]$OutDir = ''
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrEmpty($OutDir)) { $OutDir = Join-Path $RoundRoot 'logs' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Get-DescendantPids([int]$rootPid) {
    $all = Get-CimInstance Win32_Process | Select-Object ProcessId, ParentProcessId
    $out = New-Object System.Collections.Generic.List[int]
    $frontier = New-Object System.Collections.Generic.List[int]
    $frontier.Add($rootPid)
    while ($frontier.Count -gt 0) {
        $cur = $frontier[0]; $frontier.RemoveAt(0)
        foreach ($p in $all) {
            if ($p.ParentProcessId -eq $cur -and -not $out.Contains([int]$p.ProcessId)) {
                $out.Add([int]$p.ProcessId); $frontier.Add([int]$p.ProcessId)
            }
        }
    }
    return $out
}

function Measure-Phase([string]$phase, [string[]]$matlabArgs, [string]$workDir) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $MatlabExe
    # WINDOWS POWERSHELL 5.1 HAS NO ProcessStartInfo.ArgumentList (THAT
    # PROPERTY ARRIVED WITH .NET CORE), SO THE ARGUMENTS ARE PASSED AS ONE
    # QUOTED STRING.  EVERY ARGUMENT IS WRAPPED IN DOUBLE QUOTES, AND AN
    # INNER DOUBLE QUOTE WOULD BE DOUBLED (NONE OF OUR ARGUMENTS HAS ONE).
    $quoted = @()
    foreach ($a in $matlabArgs) {
        $quoted += '"' + ($a -replace '"', '""') + '"'
    }
    $psi.Arguments = ($quoted -join ' ')
    $psi.WorkingDirectory = $workDir
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    # drain the streams asynchronously so the child never blocks on a full pipe
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()

    $samples = New-Object System.Collections.Generic.List[object]
    while (-not $proc.HasExited) {
        $pids = @($proc.Id) + (Get-DescendantPids $proc.Id)
        $ws = 0; $pb = 0
        foreach ($pid_ in $pids) {
            $p = Get-Process -Id $pid_ -ErrorAction SilentlyContinue
            if ($null -ne $p) {
                try { $ws += $p.WorkingSet64 } catch {}
                try { $pb += $p.PrivateMemorySize64 } catch {}
            }
        }
        $samples.Add([pscustomobject]@{
            phase = $phase
            t_s = [math]::Round($sw.Elapsed.TotalSeconds, 3)
            working_set_bytes = [int64]$ws
            private_bytes_bytes = [int64]$pb
        })
        Start-Sleep -Milliseconds $PollMs
    }
    $sw.Stop()
    $stdout = $outTask.Result
    $stderr = $errTask.Result
    return @{
        samples = $samples
        exitCode = $proc.ExitCode
        stdout = $stdout
        stderr = $stderr
        wall_s = $sw.Elapsed.TotalSeconds
    }
}

$baselineArgs = @('-batch', 'disp(1)')
$runArgs = @('-singleCompThread', '-batch', "cd('$($RoundRoot -replace "'", "''")'); addpath('src'); md_run_all")

Write-Host "[mem] baseline: $MatlabExe $($baselineArgs -join ' ')"
$base = Measure-Phase 'baseline' $baselineArgs $RoundRoot
Write-Host "[mem] baseline done in $([math]::Round($base.wall_s,1)) s, exit $($base.exitCode)"

Write-Host "[mem] run: $MatlabExe $($runArgs -join ' ')"
$run = Measure-Phase 'run' $runArgs $RoundRoot
Write-Host "[mem] run done in $([math]::Round($run.wall_s,1)) s, exit $($run.exitCode)"

# ---- the samples ---------------------------------------------------------
# THE AGGREGATION IS DONE IN PYTHON (tools/r4_mem_summary.py): THE POWERSHELL
# SIDE ONLY SAMPLES AND WRITES THE RAW SAMPLES, SO THAT THE SUMMARY IS A
# REPRODUCIBLE SCRIPT AND NOT A HAND-ROLLED LOOP.
# NB: @($list) WRAPS THE LIST AS **ONE** ELEMENT, SO THE SAMPLES MUST BE
# EXPANDED WITH ToArray() (A LIST OF SAMPLES IS NOT A LIST OF ROWS).
$all = @($base.samples.ToArray()) + @($run.samples.ToArray())
$samplesCsv = Join-Path $OutDir 'mem_samples.csv'
$all | Export-Csv -Path $samplesCsv -NoTypeInformation -Encoding UTF8

# the run's own stdout/stderr, so that the MATLAB-side numbers are on disk
Set-Content -Path (Join-Path $OutDir 'matlab_run_stdout.log') -Value $run.stdout -Encoding UTF8
Set-Content -Path (Join-Path $OutDir 'matlab_run_stderr.log') -Value $run.stderr -Encoding UTF8
Set-Content -Path (Join-Path $OutDir 'matlab_baseline_stdout.log') -Value $base.stdout -Encoding UTF8

Write-Host "[mem] wrote $samplesCsv"
Write-Host "[mem] run exit code $($run.exitCode)   baseline exit code $($base.exitCode)"
if ($run.exitCode -ne 0) { exit $run.exitCode }
exit 0
