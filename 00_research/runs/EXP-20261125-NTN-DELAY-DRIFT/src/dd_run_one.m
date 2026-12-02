% identity_group: ORCH

function rows = dd_run_one(C, cs, ident)
%DD_RUN_ONE  One case of the controlled impact experiment.
%   rows = dd_run_one(C, cs, ident)
%
%   See tools/dd_run_cases.m for the design. This function is the
%   numerical core of that stage and lives in src/ so that a single case
%   can be exercised on its own.
%
%   TWO COMPENSATION DOMAINS are reported for every comparison:
%
%     comp_domain = 'channel'  the compensation is a property of the
%                             CHANNEL: the truth and every model are
%                             generated with the same operator, so the
%                             comparison stays symmetric. This is the
%                             domain that answers the round's question C
%                             ("after the ideal common time-variation
%                             compensation, is the per-path difference
%                             still worth modelling?").
%     comp_domain = 'signal'   the compensation is applied to the
%                             RECEIVED WAVEFORM, the way a receiver
%                             actually acts on it. This domain shows what
%                             a compensation does to a model that does not
%                             contain the drift it is designed to undo,
%                             and it is where the effect on the NOISE
%                             statistics is visible.
%
%   Model B is fitted in the 'channel' domain.

rows = cell(0, 40);
t_case = tic();

Cv = dd_variant(C, cs.M, cs.obs_fraction, cs.ref_time, cs.tau_dot_sign);
Lobs = Cv.obs_len;
guard = C.metrics_cfg.guard_samples;
is_primary = strcmp(cs.group, 'PRIMARY');

[paths, pinfo] = dd_paths(C, cs.seed, cs.v_ue_kmh, cs.ds_s, cs.asa_deg, cs.zoa_deg);
[tx, tx_imp] = dd_make_waveform(Cv, cs.seed + C.seeds.waveform_seed_offset);

base = struct('obs_len', Lobs, 't0_s', Cv.t0_s, 'tau_dot_sign', cs.tau_dot_sign);
optsC = base; optsC.env_drift = true;
optsA = base; optsA.env_drift = false;

% ---- the O0 (uncompensated) outputs: the base of the signal domain ----
yC0 = dd_propagate(tx, paths, Cv, optsC);
yA0 = dd_propagate(tx, paths, Cv, optsA);
if is_primary
    zC0 = dd_propagate(tx_imp, paths, Cv, optsC);
    zA0 = dd_propagate(tx_imp, paths, Cv, optsA);
end

% ---- the noise (the SAME realisation for the truth and every model) ---
noise = complex(zeros(Lobs, 1));
has_noise = ~isnan(cs.snr_db);
if has_noise
    rs = RandStream('mt19937ar', 'Seed', cs.seed + C.seeds.confirm_noise_base);
    npow = mean(abs(yC0).^2) / (10^(cs.snr_db/10));
    noise = sqrt(npow/2) * (randn(rs, Lobs, 1) + 1j*randn(rs, Lobs, 1));
end

ops = {'O0', 'O1', 'O2'};
models = {'A', 'B_train', 'C'};
if is_primary
    models = {'A', 'B_train', 'B_oracle', 'C'};
end

% ---- the truth of each compensation, computed ONCE ---------------------
Tch = struct();
Zch = struct();
for k = 1:numel(ops)
    op = ops{k};
    pC = optsC; pC.compensation = op;
    Tch.(op) = dd_propagate(tx, paths, Cv, pC) + noise;
    if is_primary
        Zch.(op) = dd_propagate(tx_imp, paths, Cv, pC);
    end
end

% ---- the fits, one per compensation, in the channel domain -------------
fitpar = struct();
for k = 1:numel(ops)
    op = ops{k};
    Ltr = max(1024, round(Lobs * C.fit.train_fraction));
    fitpar.(op).train = dd_fit_static(Tch.(op), tx, paths, Cv, ...
        dd_fit_opts(C, op, Ltr, cs.tau_dot_sign));
    if is_primary
        fitpar.(op).oracle = dd_fit_static(Tch.(op), tx, paths, Cv, ...
            dd_fit_opts(C, op, Lobs, cs.tau_dot_sign));
    end
end

% ---- the comparison ----------------------------------------------------
for k = 1:numel(ops)
    op = ops{k};
    pA = optsA; pA.compensation = op;
    T = Tch.(op);
    ZT = [];
    if is_primary, ZT = Zch.(op); end

    % ---- the CHANNEL domain --------------------------------------------
    for mi = 1:numel(models)
        mdl = models{mi};
        [P, Z, fp] = dd_model_out(mdl, fitpar, op, tx, tx_imp, paths, Cv, pA, noise, is_primary);
        if strcmp(mdl, 'C')
            P = T;        % the oracle's prediction IS the truth
            % ... and so is its CHANNEL OPERATOR: the truth's operator
            % under the SAME compensation operator. (Using the O0 impulse
            % response here would make the oracle's operator column
            % contradict its waveform column.)
            if is_primary, Z = ZT; end
        end
        rows = [rows; dd_row(C, cs, ident, mdl, op, 'channel', Cv, Lobs, guard, ...
            pinfo, P, T, Z, ZT, fp, noise, op, has_noise, toc(t_case))]; %#ok<AGROW>
    end

    % ---- the SIGNAL domain ---------------------------------------------
    Tsig = dd_compensate(yC0 + noise, Cv, op, struct('calibrate_eps', false));
    ZTsig = [];
    if is_primary
        ZTsig = dd_compensate(zC0, Cv, op, struct('calibrate_eps', false));
    end
    for mi = 1:numel(models)
        mdl = models{mi};
        [P0, Z0, fp] = dd_model_out(mdl, fitpar, op, tx, tx_imp, paths, Cv, pA, noise, is_primary);
        if strcmp(mdl, 'C')
            P0 = yC0 + noise;
            if is_primary, Z0 = zC0; end
        end
        Psig = dd_compensate(P0, Cv, op, struct('calibrate_eps', false));
        Zsig = [];
        if is_primary
            Zsig = dd_compensate(Z0, Cv, op, struct('calibrate_eps', false));
        end
        rows = [rows; dd_row(C, cs, ident, mdl, op, 'signal', Cv, Lobs, guard, ...
            pinfo, Psig, Tsig, Zsig, ZTsig, fp, noise, op, has_noise, toc(t_case))]; %#ok<AGROW>
    end
end
end

% =======================================================================
function [P, Z, fp] = dd_model_out(mdl, fitpar, op, tx, tx_imp, paths, Cv, pA, noise, is_primary)
switch mdl
    case 'A'
        P = dd_propagate(tx, paths, Cv, pA) + noise;
        Z = [];
        if is_primary
            Z = dd_propagate(tx_imp, paths, Cv, pA);
        end
        fp = struct('delta_c_samples',0,'delta_nu_hz',0,'gain',1, ...
                    'rel_err',NaN,'n_prop',0,'fit_len',0);
    case 'B_train'
        fp = fitpar.(op).train;
        pb = dd_shift_paths(paths, Cv, fp.delta_c_samples, fp.delta_nu_hz);
        P = fp.gain * (dd_propagate(tx, pb, Cv, pA) + noise);
        Z = [];
        if is_primary
            Z = fp.gain * dd_propagate(tx_imp, pb, Cv, pA);
        end
    case 'B_oracle'
        fp = fitpar.(op).oracle;
        pb = dd_shift_paths(paths, Cv, fp.delta_c_samples, fp.delta_nu_hz);
        P = fp.gain * (dd_propagate(tx, pb, Cv, pA) + noise);
        Z = [];
        if is_primary
            Z = fp.gain * dd_propagate(tx_imp, pb, Cv, pA);
        end
    case 'C'
        P = [];
        Z = [];
        fp = struct('delta_c_samples',0,'delta_nu_hz',0,'gain',1, ...
                    'rel_err',0,'n_prop',0,'fit_len',0);
    otherwise
        error('DD:RUN:MODEL', 'Unknown model "%s".', mdl);
end
end

% =======================================================================
function r = dd_row(C, cs, ident, mdl, op, domain, Cv, Lobs, guard, pinfo, ...
                    P, T, Z, ZT, fp, noise, op2, has_noise, wall)
m = dd_metrics(T, P, Cv, guard);
if isempty(Z) || isempty(ZT)
    mo = struct('rel_err_guard', NaN);
else
    mo = dd_metrics(ZT, Z, Cv, guard);
end

npow_before = sum(abs(noise).^2);
if has_noise
    no = dd_compensate(noise, Cv, op2, struct('calibrate_eps', false));
    npow_after = sum(abs(no).^2);
else
    npow_after = 0;
end

r = cell(1, 40);
r{1}  = cs.id;   r{2}  = cs.group;  r{3}  = cs.seed;
r{4}  = cs.v_ue_kmh; r{5} = cs.ds_s;
r{6}  = mdl;    r{7}  = op;  r{8} = domain;
r{9}  = Cv.waveform.M; r{10} = Cv.waveform.N; r{11} = Cv.waveform.df_hz;
r{12} = Cv.waveform.fs_hz; r{13} = cs.obs_fraction; r{14} = Lobs;
r{15} = cs.tau_dot_sign; r{16} = cs.ref_time; r{17} = cs.snr_db;
r{18} = pinfo.n_paths; r{19} = pinfo.max_delay_samples;
r{20} = Cv.prim.eta_delay_cells; r{21} = Cv.prim.eta_doppler_cells;
r{22} = Cv.prim.squint_hz;
r{23} = C.tau_dot_common_s * Cv.prim.T_obs_s;
r{24} = m.rel_err_full; r{25} = m.rel_err_guard; r{26} = m.snr_err_guard_db;
r{27} = mo.rel_err_guard;
r{28} = fp.delta_c_samples; r{29} = fp.delta_nu_hz; r{30} = abs(fp.gain);
r{31} = fp.rel_err; r{32} = fp.n_prop; r{33} = fp.fit_len;
if strcmp(mdl, 'B_train')
    r{34} = 'train';
elseif strcmp(mdl, 'B_oracle')
    r{34} = 'oracle';
else
    r{34} = 'none';
end
r{35} = npow_before; r{36} = npow_after;
r{37} = npow_after / max(npow_before, eps);
r{38} = wall;
r{39} = 'ok';
r{40} = ident.identity;
end

% =======================================================================
function o = dd_fit_opts(C, op, fit_len, sgn)
o = struct();
o.fit_len = fit_len;
o.env_drift = false;
o.tau_dot_sign = sgn;
o.compensation = op;
o.dc_grid = C.fit.delta_c_samples_range(1):C.fit.delta_c_samples_coarse_step: ...
            C.fit.delta_c_samples_range(2);
o.dnu_grid = C.fit.delta_nu_hz_range(1):C.fit.delta_nu_hz_coarse_step: ...
             C.fit.delta_nu_hz_range(2);
o.refine = true;
o.refine_dc_span = C.fit.refine_dc_span;
o.refine_dc_step = C.fit.delta_c_samples_fine_step;
o.refine_dnu_span = C.fit.refine_dnu_span;
o.refine_dnu_step = C.fit.delta_nu_hz_fine_step;
end
