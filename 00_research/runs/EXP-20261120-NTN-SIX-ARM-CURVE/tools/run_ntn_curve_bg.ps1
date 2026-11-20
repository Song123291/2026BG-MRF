# RUN_NTN_CURVE_BG.PS1 -- LAUNCH THE EXTENDED-SNR-CURVE ROUND IN THE BACKGROUND.
#
# ASCII ONLY ON PURPOSE: WINDOWS POWERSHELL 5.1 READS A BOM-LESS .ps1 AS
# ANSI, SO A CHINESE LITERAL IN A SCRIPT SILENTLY BECOMES MOJIBAKE (THAT
# IS WHAT BROKE THE FIRST VERSION OF THE SETUP SCRIPT).
$ErrorActionPreference = 'Stop'

$Curve = '<WORKTREE>\research\runs\EXP-20261120-NTN-SIX-ARM-CURVE'
$Matlab = '<MATLAB>\bin\matlab.exe'
$Expr = "addpath('<WORKTREE>/research/runs/EXP-20261120-NTN-SIX-ARM-CURVE'); run_nt6_curve('ALL');"

$p = Start-Process -FilePath $Matlab `
    -ArgumentList @('-batch',$Expr) `
    -WindowStyle Hidden `
    -RedirectStandardOutput "$Curve\logs\curve_stdout.log" `
    -RedirectStandardError  "$Curve\logs\curve_stderr.log" `
    -PassThru

Write-Output ("the_started_pid = " + $p.Id)
Write-Output ("the_stdout = " + "$Curve\logs\curve_stdout.log")
Write-Output ("the_stderr = " + "$Curve\logs\curve_stderr.log")
