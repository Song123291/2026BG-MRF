param([Parameter(Mandatory=$true)][string]$Root)

# Inserts a "% identity_group: XXX" header line into the listed MATLAB files.
# Only a COMMENT line is inserted; no existing line is rewritten, so the
# code cannot be corrupted by this step.

$map = @{
  'src/ns_config.m'            = 'EST'
  'src/ns_profile_cdl_b.m'     = 'EST'
  'src/ns_scale_profile.m'     = 'EST'
  'src/ns_cdl_rays.m'          = 'EST'
  'src/ns_cdl_offsets.m'       = 'EST'
  'src/ns_ang_spread.m'        = 'EST'
  'src/ns_gen_paths.m'         = 'EST'
  'src/ns_doppler.m'           = 'EST'
  'src/ns_polarization.m'      = 'EST'
  'src/ns_frac_delay.m'        = 'EST'
  'src/ns_propagate.m'         = 'EST'
  'src/ns_propagate_recon.m'   = 'EST'
  'src/ns_otfs_mod.m'          = 'EST'
  'src/ns_otfs_demod.m'        = 'EST'
  'src/ns_apply_cfo.m'         = 'EST'
  'src/ns_dd_response.m'       = 'EST'
  'src/ns_dd_analytic.m'       = 'EST'
  'src/ns_obs_interface.m'     = 'EST'
  'src/ns_case_matrix.m'       = 'EST'
  'src/ns_write_csv.m'         = 'STAT'
  'src/ns_ledger.m'            = 'ORCH'
  'src/ns_identity.m'          = 'ORCH'
  'src/ns_sha256_file.m'       = 'ORCH'
  'tools/ns_run_cases.m'       = 'EST'
  'tools/ns_run_probes.m'      = 'EST'
  'tools/ns_link_budget.m'     = 'EST'
  'tools/ns_make_figures.m'    = 'PRES'
  'tests/ns_test_analytic.m'   = 'XCHK'
  'tests/ns_test_identity.m'   = 'XCHK'
  'tests/ns_recompute_checks.m'= 'XCHK'
  'tests/ns_run_faults.m'      = 'XCHK'
}

foreach ($rel in $map.Keys) {
    $path = Join-Path $Root ($rel -replace '/', [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path $path)) { continue }
    $lines = [System.IO.File]::ReadAllLines($path)
    $tag = "% identity_group: $($map[$rel])"
    if ($lines | Where-Object { $_ -match '^\s*%\s*identity_group:' }) { continue }
    $new = @($tag, '') + $lines
    [System.IO.File]::WriteAllLines($path, $new)
    Write-Output "tagged $rel -> $($map[$rel])"
}
