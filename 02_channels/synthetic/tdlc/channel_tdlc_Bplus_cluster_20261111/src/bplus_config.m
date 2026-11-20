function C = bplus_config()
% BPLUS_CONFIG  THE FROZEN CONFIGURATION OF THE B+ CLUSTER ROUND.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111
%
% WHAT THIS ROUND ADDS TO THE B BASELINE (channel_tdlc_B_final_20261111
% and channel_tdlc_B_physical_20261111):
%   * an INTRA-CLUSTER DELAY SPREAD, taken from the specification, and
%   * a JOINT DELAY-ANGLE MODEL for the rays inside a cluster, with the
%     ray powers of equation (7.6-6).
%
% THE SOURCES (ETSI TR 38.901 V18.0.0, the PDF is read-only):
%   p.40  Step 8 and equation (7.5-26): for the TWO STRONGEST CLUSTERS the
%         rays are spread in delay over three sub-clusters with the fixed
%         offsets 0, 1.28 c_DS and 2.56 c_DS;
%   p.40  Table 7.5-5: the ray mapping of the sub-clusters
%         R1={1,2,3,4,5,6,7,8,19,20}, R2={9,10,11,12,17,18},
%         R3={13,14,15,16} and the powers 10/20, 6/20, 4/20;
%   p.40  "When intra-cluster delay spread is unspecified (i.e., N/A) the
%         value 3.91 ns is used";
%   p.43  Table 7.5-6 Part-1: the cluster delay spread c_DS
%         UMi-Street-Canyon NLOS = 11 ns,
%         UMa NLOS = max(0.25, 6.5622 - 3.4084*log10(fc)) [ns, fc in MHz]
%         => AT 20 GHz THAT IS THE 0.25 ns FLOOR;
%   p.50  clause 7.6.2.2 "Modelling of intra-cluster angular and delay
%         spreads": the offsets of equations (7.5-13)/(7.5-18) are drawn
%         INDEPENDENTLY per cluster and ray as unif(-2,2) (equation
%         (7.6-5)); the relative delay of a ray is unif(0, 2 c_DS) with
%         the sub-cluster mapping of (7.5-26) NOT applied; the ray powers
%         are P_{n,m} = P_n * w_{n,m} / sum_m w_{n,m} with the JOINT
%         weight of equation (7.6-6).
%
% THE CONDITION OF CLAUSE 7.6.2 IS RECORDED AND NOT HIDDEN: it applies
% "only when the bandwidth B is greater than c/D Hz", where D is the
% maximum antenna aperture.  A SINGLE-ANTENNA TERMINAL AT A FEW MHz DOES
% NOT MEET IT, SO MODEL B IS A RESEARCH EXTENSION OF THE SPECIFICATION
% AND NOT A STANDARD-CONFIGURED PARAMETER SET FOR THIS SCENARIO.

C = struct();
C.identity = 'channel_tdlc_Bplus_cluster_20261111';

% ---- the physical constants and the shared conditions -------------------------
C.c0_mps = 299792458;
C.N = 64;                       % the Doppler bins (unchanged)
C.df_hz = 30000;                % the subcarrier spacing of case P2 (unchanged)
C.fc_hz = 20e9;                 % the Ka downlink of TR 38.811 Table 5.1-1 D4
C.v_UE_kmh = 500;               % the TR 38.811 clause 5.2 terminal speed
C.fd_hz = C.fc_hz*(C.v_UE_kmh/3.6)/C.c0_mps;
C.ds_ns = 1000;                 % the WANTED RMS delay spread (ns)
% THE DELAY SCALING FOLLOWS EQUATION (7.7-1) OF TR 38.901 V18.0.0
% (PRINTED PAGE 76):
%     tau_{n,scaled} = tau_{n,model} * ( DS_desired / RMS(tau_model) )
% THE PREVIOUS ROUND AND THE FIRST VERSION OF THIS ROUND USED THE
% SIMPLER tau_{n,model} * DS, WHICH GIVES AN ACTUAL RMS DELAY SPREAD OF
% 2108.387 ns INSTEAD OF 1000 ns.  THE LEGACY CONVENTION IS KEPT AS A
% REFERENCE CASE SO THAT THE DIFFERENCE IS QUANTIFIED AND NOT HIDDEN.
C.delay_convention = 'TR_7.7-1';
C.legacy_delay_convention = 'tau_model_times_DS';
C.theta_v_deg = 90;             % the ground UE convention (research assumption)
C.phi_v_deg = 0;                % the azimuth fixed by the earlier rounds
C.r_earth_m = 6371000;          % TR 38.811 clause 6.5
C.sat_alt_m = 600000;           % TR 38.811 Table 5.1-1 D4 (Non-GEO to 600 km)
C.v_sat_mps = 7562.2;           % TR 38.811 clause 5.3.4.3 (600 km circular orbit)
C.sat_elevation_deg = 50;       % the registered value of the read-only LEO round
C.sat_moving_sign = +1;
C.f_sat_hz = C.sat_moving_sign*(C.v_sat_mps*C.fc_hz/C.c0_mps) ...
    *(C.r_earth_m/(C.r_earth_m+C.sat_alt_m))*cosd(C.sat_elevation_deg);

% ---- the read-only tables (the same extracted ones as the earlier rounds) -----
C.tables_dir = '<WORKTREE>/channel_tdlc_physical_expansion_20261110/tables';

% ---- the grid candidates --------------------------------------------------------
% ONLY M IS CHANGED: dnu, the frame time N/df, the alias-free Doppler range
% and the maximum representable delay 1/df ARE UNCHANGED.  THE COST IS THE
% BANDWIDTH M*df AND THE NUMBER OF CELLS.
C.M_candidates = [128 512 2048 4096];

% ---- the intra-cluster delay spread candidates ----------------------------------
% EACH ONE IS REGISTERED WITH ITS SOURCE AND ITS STATUS.
C.cDS_candidates = struct( ...
    'name', {'UMa_NLOS_20GHz', 'STD_DEFAULT', 'UMi_NLOS'}, ...
    'ns',    {0.25, 3.91, 11.0}, ...
    'source', {'TR 38.901 V18.0.0 Table 7.5-6 Part-1, UMa NLOS = max(0.25, 6.5622 - 3.4084*log10(fc)) ns, at fc = 20000 MHz this is the 0.25 ns FLOOR', ...
               'TR 38.901 V18.0.0 p.40: "When intra-cluster delay spread is unspecified (i.e., N/A) the value 3.91 ns is used"', ...
               'TR 38.901 V18.0.0 Table 7.5-6 Part-1, UMi-Street-Canyon NLOS = 11 ns'}, ...
    'status', {'the standard value FOR THE UMa NLOS SCENARIO at 20 GHz (the closest standard outdoor-mobile row); it is a SENSITIVITY REFERENCE for this NTN case and NOT an NTN-calibrated parameter', ...
               'the standard fallback value; also a SENSITIVITY REFERENCE', ...
               'a DIFFERENT ENVIRONMENT (street canyon, not an open NTN terminal): SENSITIVITY REFERENCE ONLY, and the only candidate whose spread is resolvable on any grid of this round'});

% ---- the models -------------------------------------------------------------------
% 'A' : the specification as it stands (Step 8 of clause 7.5.2): the 20 rays
%        of the TWO STRONGEST clusters are spread over three sub-clusters
%        with the offsets of (7.5-26) and the powers of Table 7.5-5; the
%        other 22 clusters have no intra-cluster delay spread and keep the
%        uniform P_n/M ray power.  IT APPLIES UNCONDITIONALLY.
% 'B' : the joint delay-angle model of clause 7.6.2.2 for EVERY cluster:
%        the relative delay is unif(0, 2 c_DS) (the cluster minimum is
%        subtracted, so the smallest relative delay is exactly zero and
%        the FIRST cluster stays causal), the offsets are unif(-2,2) and
%        the ray powers follow equation (7.6-6).  ITS CONDITION
%        (B > c/D) IS NOT MET BY A SINGLE-ANTENNA TERMINAL AT A FEW MHz,
%        SO IT IS REGISTERED AS A RESEARCH EXTENSION.
C.models = {'A','B'};

% ---- the ray counts (the user selects M_max; the convergence is checked) --------
C.M_rays_candidates = [20 40 80 160 320 640];

% ---- the seeds (fixed in advance, never searched) --------------------------------
C.seed_angle_pair = 2026111101;   % the registered B seeds
C.seed_phase = 2026111102;
C.seed_intra_delay = 2026111201;  % NEW: the intra-cluster relative delays
C.seed_intra_angle = 2026111202;  % NEW: the intra-cluster angle offsets
C.seed_extra = 2026111203;         % NEW: the sub-cluster mapping (model A)

% ---- the directories ----------------------------------------------------------------
C.root = fileparts(fileparts(mfilename('fullpath')));
C.src_dir = fullfile(C.root,'src');
C.data_dir = fullfile(C.root,'data');
C.fig_dir = fullfile(C.root,'figures');
C.res_dir = fullfile(C.root,'results');
C.log_dir = fullfile(C.root,'logs');
C.doc_dir = fullfile(C.root,'docs');

% ---- the derived grid quantities ---------------------------------------------------
for i = 1:numel(C.M_candidates)
    M = C.M_candidates(i);
    g.dtau_s = 1/(M*C.df_hz);
    g.dnu_hz = C.df_hz/C.N;
    g.bw_hz = M*C.df_hz;
    g.frame_s = C.N/C.df_hz;               % the effective frame, no CP
    g.max_delay_s = 1/C.df_hz;             % the maximum representable delay
    g.alias_free_doppler_hz = (C.N/2)*g.dnu_hz;
    g.cells = C.N*M;
    C.grids(i) = g;
end
end
