%% V599-UAMP5 v2 (GAMP rev): five Fun entry, common pilot-only observation.
% Arm 1 engine CHANGED 2026-10-09: UAMP-ΓSBL -> GMD-GAMP-SBL (GMD decomposition
% + two-module GAMP). Arms 2-5 keep the common UAMP likelihood unchanged.
% Arm identity (key / display / engine) is NOT hardcoded here: it comes from
% config/arm_identity_v2r1.m, which is the single source of truth and is gated
% by r2_preflight P3 against the frozen protocol arm keys.
% Historical V598/V599 results are not reused.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
work = fileparts(mfilename('fullpath'));
pkg = fileparts(work);
% Run ID (path adaptation): workspace input > env CURRENT_PROGRAM_RUNID > timestamp.
if ~exist('run_id', 'var') || isempty(run_id)
    run_id = getenv('CURRENT_PROGRAM_RUNID');
end
if isempty(run_id)
    run_id = ['UAMP5-CURRENT-' datestr(now, 'yyyymmdd_HHMMSS')];
end
out = fullfile(root, 'results', 'CURRENT_PROGRAM_R2', run_id);
flag_file = fullfile(pkg, 'guards', 'PREREG_FROZEN.flag');
protocol_file = fullfile(pkg, 'assets', 'protocol_v2.mat');
assert(exist(out, 'dir') ~= 7 && exist(out, 'file') == 0, ...
    'U5V2:REFUSE_OVERWRITE', 'run directory already exists: %s', out);
assert(exist(flag_file, 'file') == 2 && exist(protocol_file, 'file') == 2, ...
    'U5V2:NOT_FROZEN', 'Formal seed and model protocol is not frozen');
pr = load(protocol_file);
assert(isfield(pr,'status') && strcmp(pr.status,'FROZEN') && ...
    isfield(pr,'chan_seeds') && isfield(pr,'noise_base') && ...
    isfield(pr,'seed_clearance_sha256') && numel(pr.seed_clearance_sha256)==64, ...
    'U5V2:PROTOCOL', 'Frozen protocol or seed clearance evidence missing');
chan_seeds = pr.chan_seeds(:); noise_base = pr.noise_base;
snrs = 0:5:30; nS = numel(snrs); nA = 5; nC = numel(chan_seeds);
assert(nC > 0 && numel(unique(chan_seeds)) == nC && ...
    all(isfinite(chan_seeds)) && all(chan_seeds == fix(chan_seeds)) && ...
    all(chan_seeds >= 0) && all(chan_seeds <= 2^32-1), ...
    'U5V2:CHAN_SEEDS', 'Invalid or repeated channel seeds');
last_noise_seed = noise_base + (nC-1)*49 + (nS-1)*7;
assert(isscalar(noise_base) && isfinite(noise_base) && ...
    noise_base == fix(noise_base) && noise_base >= 0 && last_noise_seed <= 2^32-1, ...
    'U5V2:NOISE_SEEDS', 'Noise seeds must fit MATLAB twister range');
% Explicit package-only addpath (no project root, no historical dirs).
addpath(fullfile(pkg, 'config'));
addpath(fullfile(pkg, 'common'));
addpath(fullfile(pkg, 'assets'));
addpath(fullfile(pkg, 'algorithms', 'gmd_gamp_sbl'));   % arm 1 (GAMP engine)
addpath(fullfile(pkg, 'algorithms', 'gmd_prior_uamp'));  % retained, NOT called
addpath(fullfile(pkg, 'algorithms', 'bgmrf'));
addpath(fullfile(pkg, 'algorithms', 'pc_prior_uamp'));
addpath(fullfile(pkg, 'algorithms', 'hb_prior_uamp'));
addpath(fullfile(pkg, 'algorithms', 'nig_prior_uamp'));
addpath(work);
cfg = uamp5_config_v1();
assert(cfg.Tmax_outer == 30, 'U5V2:BUDGET', 'Five Fun budget must be 30');
assert(cfg.gmd_Tmax == cfg.Tmax_outer, 'U5G3:BUDGET', ...
    'GMD outer budget must equal the unified Tmax_outer');
% Arm identity: current keys / display names / engines / inner-budget text all
% come from arm_identity_v2r1 (single source; gated in r2_preflight P3).
arms     = arm_identity_v2r1('current_keys');
dispname = arm_identity_v2r1('display_names');
engines  = arm_identity_v2r1('engines');
budtext  = arm_identity_v2r1('inner_budget_text');
assert(nA == numel(arms) && numel(unique(arms)) == nA, 'U5G3:ARMS', ...
    'arm identity table size/uniqueness mismatch');
assert(strcmp(engines{1}, 'GAMP') && all(strcmp(engines(2:5), 'UAMP')), ...
    'U5G3:ENGINES', 'arm 1 must be the only GAMP-engine arm');
funs = {@fun1_gmd_gamp_sbl_v2, @fun2_bgmrf_uamp_v2, ...
    @fun3_pcprior_uamp_v2, @fun4_hbprior_uamp_v2, @fun5_nigprior_uamp_v2};
% Wiring assertion: handle -> identity order must match (arm 1 is the GAMP one).
assert(strcmp(func2str(funs{1}), 'fun1_gmd_gamp_sbl_v2') && strcmp(engines{1}, 'GAMP'), ...
    'U5G3:WIRING', 'arm 1 handle is not the GMD-GAMP-SBL wrapper');
for a = 2:nA
    assert(~contains(func2str(funs{a}), 'gmd'), 'U5G3:WIRING', ...
        'arm %d must not route through a GMD wrapper', a);
end
R = cell(nC*nS*nA,13); estimates = cell(nC*nS*nA,1);
keys = cell(nC*nS*nA,1); row = 0;
mkdir(out);
diary(fullfile(out,'formal_v2_log.txt'));
try
    for c = 1:nC
        for s = 1:nS
            % One shared observation; truth is used below for scoring only.
            CASE = case_builder_v1(chan_seeds(c),snrs(s),struct( ...
                'noise_base',noise_base,'c_index',c,'s_index',s));
            assert(isequal(CASE.ybar,mean(CASE.Y,2)) && ...
                CASE.tau_eff == CASE.sigma2/CASE.L, ...
                'U5V2:OBS_CONTRACT', 'Shared observation or effective noise mismatch');
            if c==1 && s==1
                re_u=typecast(real(CASE.A(:)),'uint8');
                im_u=typecast(imag(CASE.A(:)),'uint8');
                mdj=java.security.MessageDigest.getInstance('SHA-256');
                phi_sha=lower(sprintf('%02x',typecast(mdj.digest( ...
                    typecast([re_u;im_u].','int8')),'uint8')));
                assert(strncmp(phi_sha,'1876d3e4',8), ...
                    'U5V2:PHI_SHA', 'Unexpected sensing matrix fingerprint');
            end
            for a = 1:nA
                result = funs{a}(CASE.Y,CASE.A,CASE.sigma2,cfg);
                assert(isequal(size(result.h_hat),[size(CASE.A,2),1]) && ...
                    all(isfinite(result.h_hat)) && isfinite(result.cost) && ...
                    result.iters >= 1 && result.iters <= 30, ...
                    'U5V2:RESULT', 'Invalid estimate, cost or iteration count');
                % Timing split: only the GAMP arm instruments its decomposition
                % separately; arms 2-5 are a single solver loop (cost_iter=end2end)
                % and report cost_prep_s=NaN (NOT separately instrumented).
                if isfield(result, 'cost_prep_s')
                    cp = result.cost_prep_s; ci = result.cost_iter_s;
                    assert(isfinite(cp) && cp >= 0 && isfinite(ci) && ci >= 0, ...
                        'U5G3:TIMING', 'invalid decomposition/iteration timing');
                else
                    cp = NaN; ci = result.cost;
                end
                nmse = sum(abs(result.h_hat-CASE.truth.h).^2)/CASE.truth.h2;
                assert(isfinite(nmse) && nmse > 0, 'U5V2:NMSE', ...
                    'Nonpositive or nonfinite normalized error');
                row = row + 1;
                % obs_id = the noise seed that generated THIS observation; it is
                % the identity of the shared observation realisation and must be
                % equal across the five arms of one (chan_seed, snrp) cell.
                R(row,:) = {chan_seeds(c),snrs(s),arms{a},engines{a}, ...
                    CASE.meta.noise_seed,nmse,10*log10(nmse),result.iters, ...
                    result.stop_reason,result.cost,cp,ci,result.algorithm_version};
                estimates{row} = result.h_hat;
                keys{row} = sprintf('%d|%g|%s',chan_seeds(c),snrs(s),arms{a});
            end
        end
        if mod(c,25)==0
            save('-v7',fullfile(out,'checkpoint_v2.mat'), ...
                'R','estimates','keys','row','chan_seeds','snrs','arms');
        end
    end
    assert(row == nC*nS*nA && numel(unique(keys))==row, ...
        'U5V2:KEYS', 'Missing or duplicate result key');
    T = cell2table(R,'VariableNames',{'chan_seed','snrp_dB','arm','engine', ...
        'obs_id','NMSE_linear','NMSE_dB','iters','stop_reason','cost_s', ...
        'cost_prep_s','cost_iter_s','algorithm_version'});
    writetable(T,fullfile(out,'persample_v2.csv'));
    % Shared-observation evidence, written per case: the five arms of one
    % (chan_seed, snrp) cell MUST have been scored on one identical observation.
    % T is already numeric for these columns; R is a cell and must not be used.
    OBS = cell(nC*nS,5);
    for c = 1:nC
        for s = 1:nS
            sel = T.chan_seed==chan_seeds(c) & T.snrp_dB==snrs(s);
            assert(nnz(sel)==nA, 'U5G3:OBS_SHARED', ...
                'cell (seed=%d,snr=%g) does not have exactly %d arms', ...
                chan_seeds(c), snrs(s), nA);
            assert(numel(unique(T.obs_id(sel)))==1, 'U5G3:OBS_SHARED', ...
                'arms of one cell observed different noise seeds');
            assert(numel(unique(T.NMSE_linear(sel)))==nA, 'U5G3:OBS_SHARED', ...
                'arms of one cell produced duplicate NMSE values');
            OBS{c + (s-1)*nC, 1} = chan_seeds(c);
            OBS{c + (s-1)*nC, 2} = snrs(s);
            OBS{c + (s-1)*nC, 3} = T.obs_id(find(sel,1));
            OBS{c + (s-1)*nC, 4} = nA;
            OBS{c + (s-1)*nC, 5} = numel(unique(T.obs_id(sel)));
        end
    end
    writetable(cell2table(OBS,'VariableNames',{'chan_seed','snrp_dB', ...
        'obs_id','n_arms','n_distinct_obs_id'}),fullfile(out,'shared_observation.csv'));
    % Per-arm budget + engine registration (explicit: equal outer budget is NOT
    % equal compute across engines; the inner budget differs per arm).
    Bv = cell(nA,5);
    for a = 1:nA
        Bv(a,:) = {arms{a}, dispname{a}, engines{a}, cfg.Tmax_outer, budtext{a}};
    end
    Btab = cell2table(Bv,'VariableNames',{'arm','display_name','engine', ...
        'outer_budget','inner_budget'});
    writetable(Btab,fullfile(out,'arm_budgets.csv'));
    save('-v7',fullfile(out,'estimates_v2.mat'), ...
        'estimates','keys','chan_seeds','snrs','arms','dispname','engines');
    fprintf('V599-UAMP5-V2(GAMP-rev) COMPLETE: %d unique rows\n',row);
    for a = 1:nA
        fprintf('ARM %d %-14s display=%-13s engine=%-4s outer=%d\n', ...
            a, arms{a}, dispname{a}, engines{a}, cfg.Tmax_outer);
    end
catch err
    diary('off');
    rethrow(err);
end
diary('off');
