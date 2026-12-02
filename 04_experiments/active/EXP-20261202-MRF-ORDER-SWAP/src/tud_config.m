%!encoding UTF-8
function C=tud_config()
% TUD_CONFIG -- configuration for the TDL-C UAMP+BP + V603 v-EM diagnostics round.
% Every numeric parameter is inherited unchanged from the read-only baseline
% round BGMRF_TDLC_UAMP_BP_EM_PERF_20261029 (src/tpe_config.m). The only
% additions are the long-iteration budget, the snapshot set, the stability
% rule and the paths to the read-only inputs.
C.root=fileparts(fileparts(mfilename('fullpath')));
C.identity='TDLC_UAMP_BP_EM_DIAG_20261029_LONG240_ATTRIB_CONFIRM_V1';

% ---- inherited numeric contract (must equal the baseline exactly) ----
C.N=64; C.M=128; C.df=15000; C.K=21; C.Lg=40; C.Q=840;
C.k_min=-10; C.k_max=10; C.l_min=0; C.l_max=39;
C.n_doppler=800; C.n_delay=819; C.fd_hz=1875; C.ds_ns=1000; C.repeat_L=64;
C.P_grid=[420 588 756]; C.SNRp=0:5:30;
C.tol=0; C.damp=0.1;
C.bp_damping=0.1; C.bp_maxit=30; C.bp_tol=1e-6;
C.eta=0.4; C.beta_nu=0.3; C.beta_tau=0.3; C.v_init=0.0236921;
C.em_damping=1; C.v_box=[1e-6 1]; C.em_mass_floor=1e-3;
C.learn_field=false; C.learn_coupling=false; C.learn_noise=false;
C.coordinate_order='q=(k+10)*40+(l+1), delay-fast; A columns and BP graph both use q';
C.scope='abstract compressed linear observations; integer TDL-C approximation; fixed support geometry';

% ---- new in this round ----
C.T_max=240;                       % outer sweeps per fit, no early exit
C.snapshots=[30 60 120 240];       % pre-registered snapshot budgets
C.budget_candidates=[30 60 120 240];
C.stable_rel=1e-4;                 % pre-registered relative-change threshold
C.stable_consec=3;                 % ... held for this many consecutive sweeps
C.stable_frac_required=0.90;       % per condition point, per main arm
C.keep_full_trace_sweeps=30;       % full h/rho/vv trajectories kept for t<=30

% ---- arms ----
C.arms_main={'UAMP_BG_EMV','UAMP_MRF_EMV'};
C.arms_attrib={'UAMP_BG_FIXED','UAMP_MRF_FIXED','UAMP_BG_MATCHED_EMV'};
C.arms_all=[C.arms_main C.arms_attrib];

% ---- read-only baseline (inputs and identity anchor) ----
C.base_root='<WORKTREE>/项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_PERF_20261029';
C.base_run=fullfile(C.base_root,'runs','TDLC_30CH_30ITER_V1');
C.base_repro=fullfile(C.base_root,'runs','TDLC_REPRO_FULL_20261029');
C.base_fingerprint='ffc6196fe488d35d4db8b5472d334df2967038c4a6c2f840ba1ae73955d7047a';
C.base_registered_sources=fullfile(C.base_root,'protocol','READONLY_SOURCES.json');

% ---- seeds (all pre-registered by the baseline round) ----
C.seed.matrix=3402800001;                 % main matrix row permutation
C.seed.matrix_extra=[3402800002 3402800003]; % matrix-sensitivity permutations
C.seed.test_channel_base=2026116800;      % channel seed = base + ci
C.seed.test_noise_base=3902800000;        % noise seed  = base + 1000*ci + si
C.seed.bootstrap=391028001; C.bootstrap_B=9999;

% ---- sample partition (global ci indices; never renumbered) ----
C.dev_ci=1:30;        % already seen in the baseline round -> development/diagnostic
C.confirm_ci=31:100;  % reserved and UNSEEN until this round -> independent confirmation

% ---- attribution subset (stage B) ----
C.attrib_P=C.P_grid; C.attrib_snr=[0 10 30];

% ---- output ----
C.output=fullfile(C.root,'runs','TDLC_DIAG_T240_V1');
end
