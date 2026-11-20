function run_expansion()
% RUN_EXPANSION  BUILD, VERIFY, SAVE AND PLOT THE PHYSICAL EXPANSION ROUND.
%
% THE MAXIMUM DOPPLER IS DERIVED FROM fc AND v FOR EVERY CASE
%     fd = fc * (v_kmh/3.6) / 299792458
% AND IS NEVER TYPED IN.  THE DELAY AXIS AND THE POWER DELAY PROFILE ARE THE
% ORIGINAL TDL-C ONES.  THE DOPPLER AXIS IS BUILT IN TWO WAYS FROM THE SAME
% PHYSICAL GEOMETRY: THE CONTINUOUS PAS MODEL AND THE STANDARD 20-RAY
% REFERENCE PROGRAMME.
%
% EVERY CASE ON THE SAME GRID IS DRIVEN BY THE SAME COMPLEX GAUSSIAN FIELD.
%
% ZERO ESTIMATOR CALLS.  THE HISTORICAL DIRECTORIES ARE READ-ONLY.
%
% Usage
%   addpath('<WORKTREE>/channel_tdlc_physical_expansion_20261110');
%   run_expansion

out = fileparts(mfilename('fullpath'));
datdir = fullfile(out,'data');
figdir = fullfile(out,'figures');
tabdir = fullfile(out,'tables');
if ~exist(datdir,'dir'), mkdir(datdir); end
if ~exist(figdir,'dir'), mkdir(figdir); end

C = expansion_config();

% ---- the shared physical geometry (the same for every case) --------------
seed_geometry = 20261120;
seed_channel  = 20261121;
A = build_ray_angles_cdlc(struct('tables_dir',tabdir,'seed_geometry',seed_geometry,'n_rays',20));
P = angle_pas_continuous(A);

% ---- the shared complex Gaussian field, one per grid size ---------------
Zcache = struct();
gridN = unique(C.N(:).');
for gi = 1:numel(gridN)
    g = gridN(gi);
    st = RandStream('mt19937ar','Seed',seed_channel);
    Zcache.(sprintf('Z_%d_%d',g,128)) = randn(st,g,128) + 1i*randn(st,g,128);
end

% ---- the cases ------------------------------------------------------------
E = cell(C.n_cases,1);
for ic = 1:C.n_cases
    cfg = struct('label',C.case_label{ic},'group',C.group{ic}, ...
        'fc_Hz',C.fc_Hz(ic),'v_kmh',C.v_kmh(ic),'ds_ns',C.ds_ns(ic), ...
        'phi_v_deg',C.phi_v_deg,'theta_v_deg',C.theta_v_deg,'grid',C.grid{ic}, ...
        'source',C.source{ic});
    zkey = sprintf('Z_%d_%d',C.N(ic),C.M(ic));
    if ~isfield(Zcache,zkey)
        st = RandStream('mt19937ar','Seed',seed_channel);
        Zcache.(zkey) = randn(st,C.N(ic),C.M(ic)) + 1i*randn(st,C.N(ic),C.M(ic));
    end
    E{ic} = build_expansion_case(A,P,cfg,C.N(ic),C.M(ic),Zcache.(zkey));
    E{ic}.stats_continuous = column_stats(E{ic}.Pcont_centred,E{ic}.dnu_hz,[0.90 0.99]);
    E{ic}.stats_reference  = column_stats(E{ic}.Pref_centred,E{ic}.dnu_hz,[0.90 0.99]);
    fprintf('  case %-22s fc=%.1f GHz v=%4.0f km/h fd=%8.3f Hz DS=%4d ns  N=%3d M=%3d  rows %3d\n', ...
        E{ic}.label,E{ic}.fc_Hz/1e9,E{ic}.v_kmh,E{ic}.fd_Hz,E{ic}.ds_ns, ...
        E{ic}.N,E{ic}.M,E{ic}.stats_continuous.n_rows_nonzero);
end

% ---- the data -------------------------------------------------------------
save(fullfile(datdir,'all_cases.mat'),'E','C','A','P','-v7');

% ---- the frozen configuration table --------------------------------------
Config = C.case_label;
Group = C.group;
fc_GHz = C.fc_Hz/1e9;
v_kmh = C.v_kmh;
v_ms = C.v_kmh/3.6;
fd_Hz = C.fd_Hz;
DS_ns = C.ds_ns;
Mgrid = C.M;
Ngrid = C.N;
dtau_ns = 1./(Mgrid*15e3)*1e9;
dnu_Hz = 15e3./Ngrid;
MotionAzimuth_deg = repmat(C.phi_v_deg,C.n_cases,1);
MotionElevation_deg = repmat(C.theta_v_deg,C.n_cases,1);
AngleModel = repmat("wrapped Gaussian azimuth (cl.7.5 7.5-11/13) + folded Laplacian zenith (cl.7.5 7.5-14/16/18), rms spread matched to the 20 standard rays",C.n_cases,1);
ReferenceModel = repmat("standard 20-ray programme of cl.7.7.1, one ray per integer Doppler bin",C.n_cases,1);
DSsource = C.source;
ExpectedTotalPower = zeros(C.n_cases,1);
for ic = 1:C.n_cases
    ExpectedTotalPower(ic) = E{ic}.expected_total_power;
end
cfgTable = table(Config,Group,fc_GHz,v_kmh,v_ms,fd_Hz,DS_ns,Mgrid,Ngrid,dtau_ns,dnu_Hz, ...
    MotionAzimuth_deg,MotionElevation_deg,AngleModel,ReferenceModel,DSsource,ExpectedTotalPower);
writetable(cfgTable,fullfile(out,'frozen_config.csv'));

% ---- the per-column structure of every case ------------------------------
colRows = {};
sumRows = {};
for ic = 1:C.n_cases
    e = E{ic};
    for model = 1:2
        if model==1, S = e.stats_continuous;  mname = 'continuous_PAS'; else, S = e.stats_reference; mname = 'standard_20ray_reference'; end
        for j = 1:S.n_cols_nonzero
            colRows(end+1,:) = {e.label,mname,e.group,e.fc_Hz/1e9,e.v_kmh,e.fd_Hz,e.ds_ns, ...
                e.N,e.M,S.col(j),S.total_power(j),S.n_bins(j),S.k_min(j),S.k_max(j), ...
                S.centroid_k(j),S.rms_bins(j),S.rms_hz(j), ...
                S.k_lo(j,1),S.k_hi(j,1),S.k_width(j,1), ...
                S.k_lo(j,2),S.k_hi(j,2),S.k_width(j,2)}; %#ok<AGROW>
        end
        sumRows(end+1,:) = {e.label,mname,e.group,e.fc_Hz/1e9,e.v_kmh,e.fd_Hz,e.ds_ns,e.N,e.M, ...
            S.n_rows_nonzero,S.row_fraction,S.n_cols_nonzero,S.empty_rows_inside, ...
            S.empty_cols_inside,S.n_coefficients, ...
            e.rms_ds_pre_ns,e.rms_ds_post_ns, ...
            S.pairwise_l1_max,S.pairwise_l1_mean,S.n_identical_pairs, ...
            S.k_min_global,S.k_max_global, ...
            e.realised_energy_continuous,e.realised_energy_reference}; %#ok<AGROW>
    end
end
colTable = cell2table(colRows,'VariableNames',{'Case','Model','Group','fc_GHz','v_kmh', ...
    'fd_Hz','DS_ns','N','M','DelayCell','ColumnPower','NonzeroBins','KMin','KMax', ...
    'CentroidK','RmsK_bins','RmsK_Hz','K90Lo','K90Hi','K90Width', ...
    'K99Lo','K99Hi','K99Width'});
writetable(colTable,fullfile(out,'column_structure.csv'));

sumTable = cell2table(sumRows,'VariableNames',{'Case','Model','Group','fc_GHz','v_kmh', ...
    'fd_Hz','DS_ns','N','M','NonzeroDopplerRows','RowFraction','NonzeroDelayCols', ...
    'EmptyRowsInside','EmptyColsInside','NonzeroCoefficients', ...
    'RmsDS_pre_ns','RmsDS_post_ns','PairwiseL1_max','PairwiseL1_mean', ...
    'IdenticalColumnPairs','KMinGlobal','KMaxGlobal','RealisedEnergy_cont', ...
    'RealisedEnergy_ref'});
writetable(sumTable,fullfile(out,'model_summary.csv'));

% ---- the angle audit of the continuous model ------------------------------
angTable = table((1:24).',A.clusters.aoa_deg,A.clusters.zoa_deg, ...
    P.sigma_phi,P.b_theta,P.target_rms_phi,P.target_rms_theta, ...
    P.audit.actual_rms_phi,P.audit.actual_rms_theta, ...
    P.audit.actual_mean_phi-P.phi_c,P.audit.actual_mean_theta-P.theta_c, ...
    P.audit.norm_phi,P.audit.norm_theta, ...
    repmat(string('ETSI TR 138 901 V18.0.0 Table 7.7.1-3'),24,1), ...
    'VariableNames',{'Cluster','ClusterAzimuth_deg','ClusterZenith_deg', ...
    'SigmaAzimuth_deg','BLaplaceZenith_deg','TargetRmsAzimuth_deg','TargetRmsZenith_deg', ...
    'ActualRmsAzimuth_deg','ActualRmsZenith_deg','MeanAzimuthOffset_deg', ...
    'MeanZenithOffset_deg','NormAzimuth','NormZenith','Source'});
writetable(angTable,fullfile(out,'angle_model_audit.csv'));

% ---- the figures ----------------------------------------------------------
expansion_figures(out,figdir,E,C,A,P);

% ---- the independent verification ----------------------------------------
verify_expansion(out);

fprintf('\nEXPANSION_RUN_OK  dir=%s\n',out);
close all;
end
