function out = ep5_run_formal()
% EP5_RUN_FORMAL -- merge the slice results and write the formal outputs.
%
% The cases are run by scripts/ep5_run_slice.m in separate MATLAB processes
% (this machine's application-control policy blocks MATLAB's parallel pool).
% This script merges the slices, aggregates, and writes:
%   results/per_sample.csv     one row per (channel, SNR, arm)
%   results/summary.csv        one row per (SNR, arm)
%   results/formal_results.mat everything, including the shared dictionary,
%                              the truth and all estimates
%
% If no slice file exists the cases are run serially instead (same results).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

resdir = fullfile(root, 'results');
if ~isfolder(resdir), mkdir(resdir); end
csvPerSample = fullfile(resdir, 'per_sample.csv');

C    = ep5_config();
geom = ep5_geom(C);
par  = ep5_params(C, geom);
info = ep5_paths();

arms = {'GMD_GAMP_SBL', 'UAMP_PC_SBL', 'UAMP_HB_VBI', 'UAMP_NIG_SBL', 'BG_ANISO_MRF'};
snrs = C.snr_grid_dB;
seeds = C.test_chan_seeds;

% ------------------------------------------------- the shared dictionary
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A_stored = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);

% ------------------------------------------------- merge the slices
rec = struct('chan_seed', {}, 'snr_db', {}, 'arm', {}, 'ok', {}, ...
             'nmse_lin', {}, 'nmse_db', {}, 'iters', {}, 'stop_reason', {}, ...
             'cost_s', {}, 'err', {});
store = struct('chan_seed', {}, 'snr_db', {}, 'Y', {}, 'h_true', {}, ...
               'est', {}, 'meas_snr_db', {});
d = dir(fullfile(resdir, 'slice_*.mat'));
if isempty(d)
    error('EP5:RUN_NOSLICE', 'no slice files in %s -- run ep5_run_slice first', resdir);
end
t0 = tic();
for i = 1:numel(d)
    S = load(fullfile(resdir, d(i).name));
    rec = [rec, S.rec]; %#ok<AGROW>
    store = [store, S.store]; %#ok<AGROW>
    fprintf('merged %s : %d records\n', d(i).name, numel(S.rec));
end
fprintf('total %d records, %d cases, merged in %.1f s\n', numel(rec), numel(store), toc(t0));

% every (channel, SNR) must be present exactly once per arm
nExpect = numel(seeds)*numel(snrs);
allowPartial = false;
try
    allowPartial = evalin('base', 'ep5_allow_partial');
catch
end
for ai = 1:numel(arms)
    sel = strcmp({rec.arm}, arms{ai});
    fprintf('  %-16s %d records (expected %d)\n', arms{ai}, sum(sel), nExpect);
    if allowPartial
        if sum(sel) == 0
            warning('EP5:RUN_PARTIAL', 'arm %s has no records (partial run)', arms{ai});
        end
    else
        assert(sum(sel) == nExpect, 'EP5:RUN_COUNT', ...
            'arm %s has %d records, expected %d', arms{ai}, sum(sel), nExpect);
    end
end
nFail = sum(~[rec.ok]);
fprintf('  failures: %d of %d arm-runs (%.4f%%)\n', nFail, numel(rec), ...
    100*nFail/numel(rec));

% ------------------------------------------------- per-sample CSV
fid = fopen(csvPerSample, 'w');
assert(fid >= 0, 'EP5:RUN_CSV', 'cannot write %s', csvPerSample);
fprintf(fid, 'chan_seed,snr_db,arm,ok,nmse_linear,nmse_db,iters,stop_reason,cost_s,error\n');
for i = 1:numel(rec)
    fprintf(fid, '%d,%g,%s,%d,%s,%s,%d,%s,%s,%s\n', rec(i).chan_seed, rec(i).snr_db, ...
        rec(i).arm, rec(i).ok, fmt(rec(i).nmse_lin), fmt(rec(i).nmse_db), ...
        rec(i).iters, csvq(rec(i).stop_reason), fmt(rec(i).cost_s), csvq(rec(i).err));
end
fclose(fid);

% ------------------------------------------------- aggregation
out = aggregate(rec, arms, snrs);
out.params = par;
out.geom = geom;
out.C = C;
out.A = A_stored;
out.frozen_names = info.names;
out.frozen_paths = info.resolved;
out.frozen_sha = cellfun(@(p) ep5_sha256_file(p), info.resolved, 'UniformOutput', false);
out.arms = arms;
out.n_fail = nFail;
out.n_records = numel(rec);
out.n_channels = numel(unique([rec.chan_seed]));

save(fullfile(resdir, 'formal_results.mat'), 'out', 'rec', 'store', '-v7.3');

% ------------------------------------------------- summary CSV
fid = fopen(fullfile(resdir, 'summary.csv'), 'w');
assert(fid >= 0, 'EP5:RUN_CSV', 'cannot write the summary');
fprintf(fid, 'snr_db,arm,n_total,n_ok,n_fail,fail_frac,mean_nmse_linear,mean_nmse_db,aux_mean_db,aux_std_db,ci_lo_db,ci_hi_db,median_cost_s\n');
for si = 1:numel(snrs)
    for ai = 1:numel(arms)
        s = out.sum(si, ai);
        fprintf(fid, '%g,%s,%d,%d,%d,%s,%s,%s,%s,%s,%s,%s,%s\n', snrs(si), arms{ai}, ...
            s.n_total, s.n_ok, s.n_fail, fmt(s.fail_frac), fmt(s.mean_nmse_linear), ...
            fmt(s.mean_nmse_db), fmt(s.aux_mean_db), fmt(s.aux_std_db), ...
            fmt(s.ci_lo_db), fmt(s.ci_hi_db), fmt(s.median_cost_s));
    end
end
fclose(fid);

fprintf('\nsummary written to %s\n', resdir);
for ai = 1:numel(arms)
    fprintf('  %-16s main dB: %s\n', arms{ai}, ...
        mat2str(round([out.sum(:,ai).mean_nmse_db].', 3)));
    fprintf('  %-16s aux  dB: %s\n', arms{ai}, ...
        mat2str(round([out.sum(:,ai).aux_mean_db].', 3)));
end
end

% =======================================================================
function out = aggregate(rec, arms, snrs)
% Main curve  : mean of the LINEAR NMSE over the channels, then 10log10.
% Auxiliary   : mean of the per-channel dB NMSE.
% CI          : per-channel bootstrap (the channels are resampled with
%               replacement, 2000 draws, fixed seed).
B = 2000;
rs = RandStream('mt19937ar', 'Seed', 918273645);
out.sum = struct('n_total', {}, 'n_ok', {}, 'n_fail', {}, 'fail_frac', {}, ...
    'mean_nmse_linear', {}, 'mean_nmse_db', {}, 'aux_mean_db', {}, 'aux_std_db', {}, ...
    'ci_lo_db', {}, 'ci_hi_db', {}, 'median_cost_s', {});
out.curve = nan(numel(snrs), numel(arms));
out.ci = zeros(numel(snrs), numel(arms), 2);
out.aux = nan(numel(snrs), numel(arms));
out.snr = snrs;
out.arms = arms;
for si = 1:numel(snrs)
    for ai = 1:numel(arms)
        % every record of this (SNR, arm) pair -- one value per channel
        sel = [rec.snr_db] == snrs(si) & strcmp({rec.arm}, arms{ai});
        r = rec(sel);
        ok = [r.ok];
        lin = [r.nmse_lin];
        db  = [r.nmse_db];
        cost = [r.cost_s];
        n_ok = sum(ok);
        s = struct('n_total', numel(r), 'n_ok', n_ok, 'n_fail', numel(r)-n_ok, ...
            'fail_frac', (numel(r)-n_ok)/max(numel(r),1));
        if n_ok > 0
            v = lin(ok); v = v(isfinite(v));
            s.mean_nmse_linear = mean(v);
            s.mean_nmse_db = 10*log10(s.mean_nmse_linear);
            a = db(ok); a = a(isfinite(a));
            s.aux_mean_db = mean(a);
            s.aux_std_db = std(a);
            n = numel(v);
            bs = zeros(B,1);
            for b = 1:B
                idx = randi(rs, n, 1);
                bs(b) = 10*log10(mean(v(idx)));
            end
            s.ci_lo_db = prctile(bs, 2.5);
            s.ci_hi_db = prctile(bs, 97.5);
            s.median_cost_s = median(cost(ok));
            out.curve(si,ai) = s.mean_nmse_db;
            out.ci(si,ai,:) = [s.ci_lo_db s.ci_hi_db];
            out.aux(si,ai) = s.aux_mean_db;
        else
            s.mean_nmse_linear = NaN; s.mean_nmse_db = NaN;
            s.aux_mean_db = NaN; s.aux_std_db = NaN;
            s.ci_lo_db = NaN; s.ci_hi_db = NaN; s.median_cost_s = NaN;
        end
        out.sum(end+1) = s;
    end
end
if numel(out.sum) == numel(snrs)*numel(arms)
    tmp = out.sum;
    out.sum = reshape(tmp, numel(arms), numel(snrs)).';
end
end

function s = fmt(x)
if isnan(x), s = 'NaN'; else, s = sprintf('%.10g', x); end
end

function s = csvq(x)
x = strrep(x, '"', '""');
s = ['"' x '"'];
end
