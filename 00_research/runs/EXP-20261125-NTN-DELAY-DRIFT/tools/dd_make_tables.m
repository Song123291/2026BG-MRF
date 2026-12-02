% identity_group: STAT

function dd_make_tables(round_dir)
%DD_MAKE_TABLES  Derive the summary and gate-facing tables from per_case.csv.
%   dd_make_tables(round_dir)
%
%   THE INDEPENDENT STATISTICAL UNIT IS THE CHANNEL (not the row): every
%   row of the per-case table belongs to one channel and one condition,
%   and the pairing is by (case_id, arm label).
%
%   THE ARM LABEL
%   The gate-facing tables carry a LABEL, not a bare model name:
%       "<model>@<compensation>/<domain>"      e.g. "A@O0/channel"
%   The label is the comparison's identity: it names the model, the
%   compensation operator and the compensation domain at once, so that a
%   hypothesis can contrast two CONDITIONS of the same model
%   ("A@O2/channel" against "A@O0/channel") and not only two models.
%
%   THE GAIN AND ITS SIGN CONVENTION
%       gain = 10*log10(err_reference) - 10*log10(err_new)
%   i.e. POSITIVE means the NEW arm is better. The gain is computed from
%   the values AS STORED in the delivered CSV (the same numbers the
%   standing gate re-reads), so the delivered table and the gate's own
%   recomputation agree bit for bit.
%
%   PAIRS THAT HAVE NO GAIN
%   The dynamic oracle (model C) reproduces the truth EXACTLY (its error
%   is 0 by construction), so no finite paired gain against it is
%   defined (it would be a division by zero). Such pairs are SKIPPED and
%   counted; the comparison against the oracle is reported as the
%   ABSOLUTE error level, not as a gain.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));

C = dd_config(round_dir);
id = dd_identity(round_dir);
res = dd_read_csv(fullfile(round_dir, 'results', 'per_case.csv'));
if isempty(res)
    error('DD:TBL:EMPTY', 'results/per_case.csv is missing or empty.');
end

n = numel(res.case_id);
arm   = res.model;
comp  = res.compensation;
dom   = res.comp_domain;
grp   = res.group;
cid   = res.case_id;
err   = str2double(res.rel_err_guard);       % the metric: drift vs boundary
errf  = str2double(res.rel_err_full);
oper  = str2double(res.rel_err_operator_impulse);
fitdc = str2double(res.fit_delta_c_samples);
fitdn = str2double(res.fit_delta_nu_hz);
snrdb = str2double(res.snr_db);
eta   = str2double(res.eta_delay_cells);
wall  = str2double(res.wall_s);

if any(strcmp(res.status, 'FAILED'))
    error('DD:TBL:FAILED', 'The per-case table contains FAILED rows.');
end

% ---- the arm labels ----------------------------------------------------
lab = cell(n, 1);
for i = 1:n
    lab{i} = sprintf('%s@%s/%s', arm{i}, comp{i}, dom{i});
end
snrstr = cell(n, 1);
for i = 1:n
    if isnan(snrdb(i))
        snrstr{i} = 'NaN';
    else
        snrstr{i} = sprintf('%g', snrdb(i));
    end
end

% =======================================================================
% 1. the summary table
% =======================================================================
key = cell(n, 1);
for i = 1:n
    key{i} = sprintf('%s|%s|%s', grp{i}, snrstr{i}, lab{i});
end
ukey = unique(key, 'stable');

srows = cell(0, 15);
for k = 1:numel(ukey)
    parts = strsplit(ukey{k}, '|');
    sel = strcmp(key, ukey{k});
    e = err(sel);
    e = e(isfinite(e) & e > 0);
    if isempty(e), continue; end
    srows = [srows; {parts{1}, parts{2}, parts{3}, numel(e), ...
        median(e), mean(e), quantile(e, 0.25), quantile(e, 0.75), ...
        10*log10(median(e)), 10*log10(mean(e)), ...
        sum(e < 1e-6), median(fitdc(sel)), median(fitdn(sel)), ...
        median(eta(sel)), id.identity}]; %#ok<AGROW>
end
shdr = {'group','snr_dB','arm_label','n','median_rel_err','mean_rel_err', ...
        'q25_rel_err','q75_rel_err','median_rel_err_dB','mean_rel_err_dB', ...
        'n_below_1e-6','median_fit_delta_c','median_fit_delta_nu', ...
        'median_eta_cells','identity'};

% =======================================================================
% 2. the gate-facing per-case table
% =======================================================================
prow = cell(0, 10);
for i = 1:n
    prow = [prow; {cid{i}, snrdb(i), lab{i}, err(i), ...
        sprintf('%s/%s', comp{i}, dom{i}), dom{i}, grp{i}, ...
        errf(i), oper(i), res.status{i}}]; %#ok<AGROW>
end
phdr = {'the_case_id','the_snr_dB','the_arm','the_nmse_linear', ...
        'the_condition','the_domain','the_group','the_rel_err_full', ...
        'the_rel_err_operator','the_status'};
dd_write_csv(fullfile(round_dir, 'results', 'per_case_gate.csv'), phdr, prow);

% =======================================================================
% 3. the paired gains
% =======================================================================
% the pair set:
%   (a) two models under the SAME compensation (the model comparison)
%   (b) the SAME model under two compensations (the compensation
%       comparison: O1 against O0, O2 against O0)
models = {'A', 'B_train', 'B_oracle', 'C'};
ops    = {'O0', 'O1', 'O2'};
pairs = cell(0, 4);
for o = 1:numel(ops)
    for a = 1:numel(models)
        for b = 1:numel(models)
            if a == b, continue; end
            pairs(end+1, :) = {models{a}, ops{o}, models{b}, ops{o}}; %#ok<AGROW>
        end
    end
end
for a = 1:numel(models)
    pairs(end+1, :) = {models{a}, 'O1', models{a}, 'O0'}; %#ok<AGROW>
    pairs(end+1, :) = {models{a}, 'O2', models{a}, 'O0'}; %#ok<AGROW>
end

gkey = cell(n, 1);
for i = 1:n
    gkey{i} = sprintf('%s|%s|%s', grp{i}, snrstr{i}, dom{i});
end
ugkey = unique(gkey, 'stable');

grows = cell(0, 14);
nskip = 0;
for k = 1:numel(ugkey)
    parts = strsplit(ugkey{k}, '|');
    g = parts{1}; s = parts{2}; d = parts{3};
    sel = strcmp(gkey, ugkey{k});
    ids = unique(cid(sel));
    for p = 1:size(pairs, 1)
        newl = sprintf('%s@%s/%s', pairs{p,1}, pairs{p,2}, d);
        refl = sprintf('%s@%s/%s', pairs{p,3}, pairs{p,4}, d);
        gains = [];
        for i = 1:numel(ids)
            in = find(sel & strcmp(cid, ids{i}) & strcmp(lab, newl));
            ir = find(sel & strcmp(cid, ids{i}) & strcmp(lab, refl));
            if numel(in) ~= 1 || numel(ir) ~= 1, continue; end
            vn = err(in); vr = err(ir);
            if ~(vn > 0) || ~(vr > 0)
                % no finite gain: the oracle's error is exactly zero
                nskip = nskip + 1;
                continue;
            end
            gains(end+1) = 10*log10(vr) - 10*log10(vn); %#ok<AGROW>
        end
        if isempty(gains), continue; end
        [m, lo, hi] = dd_bootstrap_ci(gains, 9999, 20261126);
        grows = [grows; {newl, refl, numel(gains), sum(gains > 0), m, ...
            median(gains), lo, hi, 100*sum(gains > 0)/numel(gains), ...
            g, str2double(s), d, '', id.identity}]; %#ok<AGROW>
    end
end
ghdr = {'the_arm_new','the_arm_reference','the_n','the_n_pos', ...
        'the_mean_gain_dB','the_median_gain_dB','the_ci95_lo_dB', ...
        'the_ci95_hi_dB','the_pct_pos','the_group','the_snr_dB', ...
        'the_domain','the_condition','identity'};
% the_condition of a pair: the new arm's condition when both agree, and
% the explicit contrast otherwise
for i = 1:size(grows, 1)
    nw = grows{i,1}; rf = grows{i,2};
    cn = strsplit(nw, '@'); cr = strsplit(rf, '@');
    if strcmp(cn{2}, cr{2})
        grows{i,13} = cn{2};
    else
        grows{i,13} = sprintf('%s vs %s', cn{2}, cr{2});
    end
end
dd_write_csv(fullfile(round_dir, 'results', 'gains.csv'), ghdr, grows);
dd_write_csv(fullfile(round_dir, 'results', 'summary.csv'), shdr, srows);

fprintf('tables: %d per-case rows, %d summary rows, %d gain rows, %d pairs without a finite gain\n', ...
    n, size(srows,1), size(grows,1), nskip);
fprintf('tables: the median wall time per case is %.1f s\n', median(wall));
end

% =======================================================================
function [m, lo, hi] = dd_bootstrap_ci(v, B, seed)
%DD_BOOTSTRAP_CI  A paired percentile bootstrap with a fixed seed.
m = mean(v);
if numel(v) < 2
    lo = m; hi = m; return;
end
rs = RandStream('mt19937ar', 'Seed', seed);
idx = randi(rs, numel(v), B, numel(v));
boot = mean(v(idx), 2);
lo = quantile(boot, 0.025);
hi = quantile(boot, 0.975);
end
