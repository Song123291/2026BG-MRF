#!/usr/bin/env python
# MAKE_PROVENANCE.PY -- WRITE THE PARAMETER-PROVENANCE TABLE.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python make_provenance.py <OUT_CSV>
#
# EVERY ROW IS ONE PARAMETER. THE COLUMNS ARE:
#   the_parameter   THE NAME
#   the_value       THE VALUE (AS DELIVERED)
#   the_layer       THE LAYER: STANDARD / SCENARIO / RESEARCH
#                   (标准层 / 场景层 / 研究层)
#   the_source      THE SOURCE: THE STANDARD NUMBER + THE CLAUSE / TABLE +
#                   THE PRINTED PAGE, OR THIS PROJECT's FILE AND LINE
#   the_verdict     PRESCRIBED_BY_THE_STANDARD / RESEARCH_CHOICE
#   the_note        THE ONE-SENTENCE JUDGEMENT AND ITS REASON
#
# THE STANDARD CITATIONS IN THIS TABLE WERE **VERIFIED AGAINST THE TEXT**
# OF TR 38.811 V15.4.0 (the PDF text layer plus the WinRT-rasterised page
# images for every table and every equation whose symbols the text layer
# drops). THE VERIFICATION RECORD IS
#   99_quarantine/std_verify_38xxx/VERIFICATION_TABLE.md
# A PARAMETER IS ONLY LABELLED "PRESCRIBED BY THE STANDARD" IF THE
# STANDARD'S OWN TEXT SAYS IT; EVERYTHING ELSE IS A RESEARCH CHOICE AND
# SAYS SO.
import csv
import os
import sys

COLUMNS = ["the_parameter", "the_value", "the_layer", "the_source",
           "the_verdict", "the_note"]

STD = "PRESCRIBED_BY_THE_STANDARD"
RSH = "RESEARCH_CHOICE"
L_STD = "STANDARD"
L_SCN = "SCENARIO"
L_RSH = "RESEARCH"

ROWS = [
    # ---- STANDARD LAYER: the channel-model structure and the kinematics
    ["the_common_satellite_doppler_formula",
     "f_d,shift = (v_sat/c) * (R/(R+h)) * cos(alpha_model) * f_c",
     L_STD, "TR 38.811 V15.4.0 Sec.6.9.2 (p91); identically Sec.6.7.1 (p61)",
     STD,
     "The standard states this formula. It is displayed WITHOUT an equation number. "
     "Scope caveat: Sec.6.9.2 is the TDL sub-clause; for the CDL profile this project "
     "simulates, Sec.6.9.1 (p89) routes the Doppler calculation to Sec.6.8.1 (p86), which "
     "gives only the general vector form. Any sentence saying the standard specifies this "
     "formula FOR THE CDL PROFILE is the researcher's interpretation, not a quotation."],
    ["the_common_doppler_value_f_sat", "29637.220476 Hz", L_STD,
     "the formula above + TR 38.811 Sec.5.3.4.3 (p35-p36) for v_sat + Sec.6.3 (p45) for R",
     STD,
     "Formula-derived from standard values. Recomputed: 29637.22047551888 Hz "
     "(difference from the registered value 4.8e-7 Hz)."],
    ["the_satellite_orbit_speed_v_sat", "7562.2 m/s", L_STD,
     "TR 38.811 V15.4.0 Sec.5.3.4.3 (p35 and p36)", STD,
     "Prescribed. The standard gives the ORBITAL speed, not a ground-projected speed; "
     "this project keeps that reading."],
    ["the_earth_radius_R", "6371 km", L_STD,
     "TR 38.811 V15.4.0 Sec.6.3 (p45)", STD,
     "Prescribed. The earlier project pointer (Annex B p111 and Sec.6.4) was WRONG: "
     "Annex B (p126) carries only the NTN phase-noise masks and Sec.6.4 (p45) is "
     "Antenna modelling."],
    ["the_speed_of_light_c", "299792458 m/s", L_STD, "the SI exact definition of the metre",
     STD, "External definition, not a 3GPP value."],
    ["the_per_ray_doppler_projection",
     "nu = (fc/c) * |v| * sin(theta) * cos(phi - phi_v)", L_RSH,
     "项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/src/ns_doppler.m",
     RSH,
     "RESEARCH CHOICE (implementation convention). The expression agrees with TR 38.901 "
     "Sec.7.5.2 eq. (7.5-25), but that equation is an image in the local text layer and "
     "was NOT verified verbatim in this round, so no standard number is attached."],
    ["the_ntn_cdl_b_profile_shape", "4 clusters x 20 rays", L_STD,
     "TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 (p89) for the cluster count and "
     "Sec.6.7.2 Table 6.7.2-2a (p65) for M = 20", STD,
     "Prescribed. '20 rays per cluster' also appears in Table 6.7.2-1b (p64)."],
    ["the_ntn_cdl_b_angular_parameters",
     "c_ASA = 15 deg, c_ZSA = 7 deg, c_ASD = 0 deg, c_ZSD = 0 deg", L_STD,
     "TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 (p89)", STD, "Prescribed, cell by cell."],
    ["the_ntn_cdl_b_fixed_xpr", "10 dB", L_STD,
     "TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 (p89)", STD,
     "Prescribed. This is the PROFILE's fixed XPR. The Sec.6.7.2 SCENARIO XPR is a random "
     "distribution (Table 6.7.2-2a, p65: mu = 16.3 dB, sigma = 11.5 dB at 50 deg); the two "
     "must not be mixed."],
    ["the_ntn_cdl_b_normalised_cluster_delays", "0 / 0.7249 / 0.7410 / 5.7392", L_STD,
     "TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 (p89), the Normalized delay column", STD,
     "Prescribed. The largest normalised delay 5.7392 enters the candidate-grid delay rule."],
    ["the_cdl_ray_generation_procedure", "the procedure this project implements", L_RSH,
     "CONFIG.json scenario.rays_per_cluster.source", RSH,
     "RESEARCH CHOICE. The '20' is prescribed (see above), but the attribution to "
     "TR 38.901 Sec.7.8 is NOT VERIFIABLE: TR 38.811 V15.4.0 contains no delegation to "
     "Sec.7.8 (Sec.6.9.1 delegates only to Sec.7.7.3, 7.7.5.1 and 7.7.6). The attribution "
     "is therefore dropped."],

    # ---- SCENARIO LAYER: which deployment, where, at what frequency
    ["the_deployment_scenario_D3",
     "non-GEO down to 600 km; around 2 GHz; 100% outdoors; up to 3GPP class 3 UE", L_SCN,
     "TR 38.811 V15.4.0 Sec.5.1 Table 5.1-1 (p24), the Deployment-D3 column", STD,
     "Prescribed. The standard says 'Around 2 GHz'."],
    ["the_carrier_frequency_fc", "2 GHz", L_SCN,
     "TR 38.811 V15.4.0 Sec.5.1 Table 5.1-1 (p24) 'Around 2 GHz'; Sec.5.3.4.3.1 (p36) "
     "'Case at 2 GHz'; Annex A Table A-1 (p125) 'Carrier Frequency 2 GHz'", STD,
     "Prescribed. The standard writes 'around 2 GHz'; presenting 2.000 GHz as an EXACT "
     "standard value is only acceptable with that attribution."],
    ["the_satellite_altitude_h", "600 km", L_SCN,
     "TR 38.811 V15.4.0 Sec.5.1 Table 5.1-1 (p24), the D3 reference point", STD,
     "Prescribed."],
    ["the_reference_elevation_alpha_model", "50 deg", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 caption (p89) and the body text on p88",
     STD,
     "Prescribed. Do NOT quote the 'ZODs equal to 190 deg' sentence on p88: it contradicts "
     "eq. (6.9-1) on the same page and the 140 deg listed in every profile table."],
    ["the_band_and_environment", "dense urban, NLOS, S band", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-2a caption (p64)", STD, "Prescribed."],
    ["the_rms_delay_spread_target",
     "log10(DS/1s) median -7.34, standard deviation 0.51", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-2a (p64), the 50 deg column", STD,
     "Prescribed. The standard stores the log-mean (mu_lgDS) and the log-standard deviation "
     "(sigma_lgDS); DS_median = 10^(-7.34) s."],
    ["the_angular_spread_targets",
     "mu_lgASA = 1.48 (10^1.48 deg); mu_lgZSA = 1.44 (10^1.44 deg)", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-2a (p64), the 50 deg column", STD,
     "Prescribed."],
    ["the_clutter_loss_dense_urban_sband_nlos_50deg", "26.8 dB", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.6.2 Table 6.6.2-1 (p49), the 50 deg S-band row, the CL column",
     STD, "Prescribed. Used only in the source round's link-budget document."],
    ["the_shadow_fading_std_nlos_los", "10.6 dB (NLOS) / 3.1 dB (LOS)", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.6.2 Table 6.6.2-1 (p49), the 50 deg S-band sigma_SF column",
     STD, "Prescribed. Used only in the source round's link-budget document."],
    ["the_los_probability_dense_urban_50deg", "53.7 %", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.6.1 Table 6.6.1-1 (p48)", STD,
     "Prescribed. The standard takes the nearest reference elevation angle; this project "
     "uses exactly 50 deg, so no interpolation is involved."],
    ["the_slant_range_and_fspl_formulas",
     "d = sqrt(R_E^2 sin^2 a + h_0^2 + 2 h_0 R_E) - R_E sin a ; "
     "FSPL = 32.45 + 20log10(fc_GHz) + 20log10(d_m)", L_SCN,
     "TR 38.811 V15.4.0 Sec.6.6.2 eq. (6.6-3) and eq. (6.6-2) (p48)", STD,
     "Prescribed. Used only in the source round's link-budget document."],
    ["the_ue_speed_envelopes_standard", "500 km/h (high-speed trains) and 1000 km/h (aircraft)",
     L_SCN, "TR 38.811 V15.4.0 Sec.5.2 (p26), 'NTN terminal Speed'", STD,
     "Prescribed. The earlier project pointer (p24) was wrong: p24 is Sec.5.1 / Table 5.1-1."],
    ["the_satellite_eirp_reference_point", "36 dBW/MHz", L_SCN,
     "TR 38.811 V15.4.0 Annex A Table A-1 (p125)", STD,
     "Prescribed as a NUMBER, but it belongs to ANOTHER SCENARIO (NGSO at 1500 km, "
     "suburban, 5 MHz). It is used here only as a CALIBRATION ANCHOR; presenting it as the "
     "EIRP requirement of the D3 scenario is a research choice. The earlier project pointer "
     "(p107) was wrong: p107 is Sec.7.3.3.1.1."],
    ["the_ue_rf_characteristics",
     "handheld S band: 0 dBi Tx/Rx, NF 9 dB, Ta = T0 = 290 K, G/T = -33.6 dB/K", L_SCN,
     "TR 38.811 V15.4.0 Sec.4.4 Table 4.4-1 (p20)", STD,
     "Prescribed. The earlier project pointer (p23) was wrong: p23 is Sec.4.7. NOTE 1's G/T "
     "formula is G/T = Ga - NF - 10*LOG(To + (Ta-To)/(10^(0.1*NF))), NOT the "
     "'100*1.1^(NF/10)' form the project had quoted; the value is unaffected because "
     "Ta = To."],

    # ---- RESEARCH LAYER: this project's own choices
    ["the_ue_main_speed", "300 km/h", L_RSH,
     "CONFIG.json mobility.v_ue_kmh_main (the source round classes it system_design)", RSH,
     "RESEARCH CHOICE. The standard lists only 500 and 1000 km/h as evaluation envelopes; "
     "300 km/h is a researcher-chosen design point."],
    ["the_ue_speed_sensitivity_points", "120 / 500 km/h", L_RSH,
     "CONFIG.json mobility.v_ue_kmh_sensitivity", RSH,
     "RESEARCH CHOICE. 120 km/h appears NOWHERE in TR 38.811 V15.4.0 (exhaustive search over "
     "all 127 pages); only 500 km/h is a standard envelope."],
    ["the_ue_motion_azimuth", "0 deg (due north)", L_RSH,
     "CONFIG.json mobility.ue_azimuth_deg", RSH,
     "RESEARCH CHOICE: a declared modelling convention, fixed BEFORE any result and never "
     "adjusted afterwards."],
    ["the_receiver_frame", "local ENU (x East, y North, z Up)", L_RSH,
     "CONFIG.json mobility.receiver_frame", RSH, "RESEARCH CHOICE: a declared convention."],
    ["the_common_doppler_sign_convention", "approaching = positive", L_RSH,
     "CONFIG.json common_doppler.sign_convention", RSH,
     "RESEARCH CHOICE: a declared convention; the receding case is the exact sign mirror."],
    ["the_antenna_and_polarisation_model",
     "single stream, omnidirectional 0 dBi, the profile XPR folded into the per-ray complex gain",
     L_RSH, "CONFIG.json channel_impl.antenna and channel_impl.polarisation", RSH,
     "RESEARCH CHOICE (modelling convention). The 0 dBi handheld S-band figure itself is "
     "prescribed (TR 38.811 Table 4.4-1, p20). No hidden toolbox antenna pattern is used."],
    ["the_otfs_waveform_and_grid",
     "reduced-CP OTFS; M = 1024; N = 128; df = 15 kHz; fs = 15.36 MHz; dnu = 117.1875 Hz; "
     "dtau = 65.104167 ns; CP = 64 samples", L_RSH,
     "CONFIG.json waveform.* and the upstream config_snapshot ntn_grid_N / ntn_grid_M", RSH,
     "RESEARCH CHOICE: a research waveform. It must NOT be claimed to be a standardised NR "
     "air interface."],
    ["the_fractional_delay_filter", "49 taps, Kaiser window, beta = 8", L_RSH,
     "CONFIG.json channel_impl.frac_delay_*", RSH,
     "RESEARCH CHOICE: the length is chosen so that the composite channel length plus the "
     "filter group delay fits inside the 64-sample CP."],
    ["the_candidate_grid_Q", "340 (17 Doppler rows x 20 delay columns)", L_RSH,
     "EXP-20261120-NTN-SIX-ARM/src/nt6_config.m, the C.ntn.* rule", RSH,
     "RESEARCH CHOICE (derived from standard values). The Doppler half-width comes from the "
     "500 km/h envelope; the delay extent from the largest registered DS design point times "
     "the profile's largest normalised delay 5.7392. It is NOT derived from the realisation."],
    ["the_pilot_count_P", "238 = round(0.7 * 340)", L_RSH,
     "EXP-20261120-NTN-SIX-ARM/src/nt6_config.m (C.ntn.p_ratio = 0.7)", RSH,
     "RESEARCH CHOICE: the 0.7 compression ratio is inherited from the source framework."],
    ["the_estimation_target", "the integer-grid path-gain map (4-13 occupied cells)", L_RSH,
     "OI-008 (adjudicated) and the EXP-20261112-NTN-SCENARIO report", RSH,
     "RESEARCH CHOICE (a PROXY target). This is NOT the physical channel; the absolute NMSE "
     "level must NOT be placed side by side with the TDL-C six-arm figure (TIV-007)."],
    ["the_measurement_operator_A",
     "a random subsample of the rows of the Q-point DFT, scaled by sqrt(Q/P)", L_RSH,
     "EXP-20261120-NTN-SIX-ARM/src/nt6_matrix.m", RSH,
     "RESEARCH CHOICE (an approximation of a sensing operator). It is explicitly NOT an NR "
     "air interface."],
    ["the_noise_variance_rule",
     "tau = norm(A*h)^2 / P * 10^(-SNR/10), derived from the channel of record's energy",
     L_RSH, "EXP-20261120-NTN-SIX-ARM/src/nt6_observation.m", RSH,
     "RESEARCH CHOICE (inherited from the source round). It is equivalent to ASSUMING the "
     "receiver knows the signal energy exactly; that assumption is declared as risk R6."],
    ["the_outer_budget_and_arm_hyperparameters", "30; every arm's hyper-parameters inherited "
     "verbatim", L_RSH, "ALG-SIXARM-REPAIRED-v1.0 in 00_research/ALGORITHM_BASELINE.md", RSH,
     "RESEARCH CHOICE (inherited). Nothing is re-tuned in this round."],
    ["the_public_doppler_compensation_condition",
     "IDEAL_CFO (perfect knowledge of f_sat)", L_RSH,
     "EXP-20261120-NTN-SIX-ARM/config_snapshot.yaml, observation_doppler_condition", RSH,
     "RESEARCH CHOICE (an UPPER BOUND, not a deployment condition). It is not receiver "
     "performance; premise TIV-006. This round (EXP-20261122-NTN-CFORESID) adds the "
     "residual-compensation contrast."],
    ["the_residual_compensation_conditions",
     "fixed residuals 0 / 1 / 5 / 10 / 20 / 117.1875 Hz; per-case uniform residuals "
     "U(-5,+5) and U(-20,+20) Hz; one split-model condition at 20 Hz", L_RSH,
     "EXP-20261122-NTN-CFORESID/config_snapshot.yaml (cfo_*) and card.md Sec.6.2", RSH,
     "RESEARCH CHOICE (a contrast design). 117.1875 Hz equals dnu and is the grid-slip "
     "landmark. The random residual is a DECLARED estimation-error model, NOT the measured "
     "error distribution of any synchroniser."],
    ["the_statistics",
     "paired bootstrap, 9999 replicates, seed 391028001, pointwise intervals, the CHANNEL is "
     "the resampling unit", L_RSH,
     "EXP-20261120-NTN-SIX-ARM/src/nt6_bootstrap_mean.m and "
     "EXP-20261122-NTN-CFORESID/src/cfo_stats.m", RSH,
     "RESEARCH CHOICE (the project's registered statistics). The independent unit is the "
     "channel, never the sample point."],
    ["the_execution_environment_blas_threads", "maxNumCompThreads = 6", L_RSH,
     "EXP-20261122-NTN-CFORESID/src/cfo_config.m (cfo_max_num_comp_threads) and "
     "tools/probe_threads.m", RSH,
     "RESEARCH CHOICE (a reproduction requirement). The observation's input hash is sensitive "
     "to the BLAS thread count: the upstream's hash is reproduced ONLY at that count, so the "
     "count is part of this round's identity."],
    ["the_channel_realisations", "40 model-generated realisations (the registered seeds)", L_RSH,
     "EXP-20261112-NTN-SCENARIO/protocol/SEEDS.csv", RSH,
     "RESEARCH CHOICE (model-generated). NOT a measured channel: they are realisations "
     "produced under the TR 38.811 based model."],
]


def main():
    if len(sys.argv) < 2:
        sys.exit("usage: make_provenance.py <OUT_CSV>")
    out = sys.argv[1]
    d = os.path.dirname(os.path.abspath(out))
    if d and not os.path.isdir(d):
        os.makedirs(d)
    with open(out, "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh, quoting=csv.QUOTE_ALL, lineterminator="\n")
        w.writerow(COLUMNS)
        for r in ROWS:
            assert len(r) == len(COLUMNS), "row has %d fields, expected %d: %s" % (
                len(r), len(COLUMNS), r[0])
            w.writerow(r)
    print("PROVENANCE: %s (%d rows)" % (out, len(ROWS)))


if __name__ == "__main__":
    main()
