function ep5_run_slice(k, N, armsList, nChanMax)
% EP5_RUN_SLICE -- run one slice of the cases in its own MATLAB process.
%
%   k          : the slice index (1..N)
%   N          : the number of slices
%   armsList   : optional cellstr of arms (default: the five formal arms)
%   nChanMax   : optional limit on the number of channels (default: all)
%
% This machine's Windows application-control policy blocks MATLAB's
% parallel-pool session DLL (nativesession.dll), so the parallelism is
% provided by launching N independent processes instead.  The cases are
% independent and each is fully determined by its seeds, so the split does
% not change any result: the merged output is identical to a serial run.
%
% Each slice writes results/slice_<k>.mat (the per-sample records and the
% shared inputs / truth / estimates of its cases) and checkpoints after
% every case, so the run is resumable.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
if nargin < 4, nChanMax = []; end

resdir = fullfile(root, 'results');
if ~isfolder(resdir), mkdir(resdir); end

C    = ep5_config();
geom = ep5_geom(C);
par  = ep5_params(C, geom);
if nargin < 3 || isempty(armsList)
    arms = {'GMD_GAMP_SBL', 'UAMP_PC_SBL', 'UAMP_HB_VBI', 'UAMP_NIG_SBL', 'BG_ANISO_MRF'};
else
    arms = armsList;
end
snrs = C.snr_grid_dB;
seeds = C.test_chan_seeds;

% interleaved assignment: slice k takes the channels k, k+N, k+2N, ...
pool = seeds;
if ~isempty(nChanMax), pool = pool(1:min(numel(pool), nChanMax)); end
myCh = pool(k:N:end);
fprintf('slice %d/%d : %d channels (%s ... %s)\n', k, N, numel(myCh), ...
    mat2str(myCh(1)), mat2str(myCh(end)));

jobs = zeros(numel(myCh)*numel(snrs), 3);
r = 0;
for ci = 1:numel(myCh)
    % the registered noise-seed formula uses the GLOBAL channel index
    gi = find(seeds == myCh(ci), 1);
    for si = 1:numel(snrs)
        r = r + 1;
        jobs(r,:) = [myCh(ci), snrs(si), C.test_noise_base + (gi-1)*7 + (si-1)];
    end
end

out = fullfile(resdir, sprintf('slice_%02d.mat', k));

% resume: if a partial slice file exists, skip the cases it already holds
rec0 = struct('chan_seed', {}, 'snr_db', {}, 'arm', {}, 'ok', {}, ...
              'nmse_lin', {}, 'nmse_db', {}, 'iters', {}, 'stop_reason', {}, ...
              'cost_s', {}, 'err', {});
store0 = struct('chan_seed', {}, 'snr_db', {}, 'Y', {}, 'h_true', {}, ...
                'est', {}, 'meas_snr_db', {});
done = containers.Map('KeyType','char','ValueType','logical');
if isfile(out)
    S = load(out);
    if isfield(S,'rec')
        rec0 = S.rec; store0 = S.store;
        for i = 1:numel(store0)
            done(sprintf('%d|%.1f', store0(i).chan_seed, store0(i).snr_db)) = true;
        end
        fprintf('  resuming: %d cases already done\n', numel(store0));
    end
end

% keep only the jobs that are not done yet
keep = true(size(jobs,1),1);
for j = 1:size(jobs,1)
    key = sprintf('%d|%.1f', jobs(j,1), jobs(j,2));
    if isKey(done, key), keep(j) = false; end
end
jobs = jobs(keep,:);
fprintf('  %d cases to run in this slice\n', size(jobs,1));

opts = struct('nWorkers', 1, 'chunk', 1, 'tag', sprintf('slice%02d', k));
opts.progress = @(r, s) local_progress(k, rec0, store0, r, s);
[rec, store] = ep5_par_cases(jobs, arms, par, opts);

rec = [rec0, rec]; %#ok<AGROW>
store = [store0, store]; %#ok<AGROW>
save(out, 'rec', 'store', '-v7.3');
fprintf('slice %d/%d finished: %d cases -> %s\n', k, N, numel(store), out);
end

% =======================================================================
function local_progress(k, rec0, store0, rec, store)
% checkpoint after every case into the slice file itself: a 10-hour run must
% survive an interruption, and the merge refuses an incomplete set.
root = fileparts(fileparts(mfilename('fullpath')));
out = fullfile(root, 'results', sprintf('slice_%02d.mat', k));
rec = [rec0, rec]; %#ok<AGROW>
store = [store0, store]; %#ok<AGROW>
save(out, 'rec', 'store', '-v7.3');
end
