function [rec, store] = ep5_par_cases(jobs, arms, par, opts)
% EP5_PAR_CASES -- run a list of cases, in parallel.
%
%   jobs : N x 3 matrix, [chan_seed, snr_db, noise_seed]
%   arms : cellstr of the arm ids to run
%   par  : the registered arm parameters (ep5_params)
%   opts : struct with fields
%            .nWorkers  number of parallel workers (default 12)
%            .chunk     number of cases per checkpointed chunk (default 28)
%            .tag       a label for the log
%            .progress  a function handle called after each chunk
%
% Every case builds its own physical channel and its own noise, and the arms
% of that case share the SAME A, Y and sigma2.  The truth is used only for
% scoring.  Failures are recorded, never dropped.
%
% The cases are independent, so the parallel execution does not change any
% result: each case is fully determined by its seeds.
%
% 2026-10-29
if nargin < 4, opts = struct(); end
if ~isfield(opts, 'nWorkers'), opts.nWorkers = 12; end
if ~isfield(opts, 'chunk'),    opts.chunk = 28; end
if ~isfield(opts, 'tag'),      opts.tag = 'cases'; end
if ~isfield(opts, 'progress'), opts.progress = []; end;

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
C    = ep5_config();
geom = ep5_geom(C);

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);

n = size(jobs,1);
rec = struct('chan_seed', {}, 'snr_db', {}, 'arm', {}, 'ok', {}, ...
             'nmse_lin', {}, 'nmse_db', {}, 'iters', {}, 'stop_reason', {}, ...
             'cost_s', {}, 'err', {});
store = struct('chan_seed', {}, 'snr_db', {}, 'Y', {}, 'h_true', {}, ...
               'est', {}, 'meas_snr_db', {});

t_all = tic();
for c0 = 1:opts.chunk:n
    c1 = min(c0 + opts.chunk - 1, n);
    idx = c0:c1;
    m = numel(idx);
    recC = cell(m,1); stoC = cell(m,1);
    if opts.nWorkers > 1
        parfor j = 1:m
            job = jobs(idx(j), :);
            [recC{j}, stoC{j}] = local_case(job(1), job(2), job(3), arms, par, ...
                                            C, geom, A, Xdd);
        end
    else
        % no parallel pool on this machine (the Windows application-control
        % policy blocks MATLAB's nativesession.dll), so the slice runs
        % serially in its own process
        for j = 1:m
            job = jobs(idx(j), :);
            [recC{j}, stoC{j}] = local_case(job(1), job(2), job(3), arms, par, ...
                                            C, geom, A, Xdd);
        end
    end
    for j = 1:m
        rec = [rec, recC{j}]; %#ok<AGROW>
        store = [store, stoC{j}]; %#ok<AGROW>
    end
    el = toc(t_all);
    fprintf('  %s: %d/%d cases done, elapsed %.1f s, eta %.1f min\n', ...
        opts.tag, c1, n, el, (n - c1)*el/max(c1,1)/60);
    if ~isempty(opts.progress), opts.progress(rec, store); end
end
end

% =======================================================================
function [rec, sto] = local_case(seed, snr, nseed, arms, par, C, geom, A, Xdd)
% One physical channel realisation, one noise realisation, all arms.
ep5_paths();                           % per-worker identity check
L = ep5_link(C, Xdd, seed);
cs = ep5_case(C, geom, ep5_otfs_tx(Xdd, C), A, L.pathGains, L.coeff, L.yPhys, ...
              snr, nseed, false);
cs.A = A;
R = ep5_arms(cs, geom, par, arms);
rec = struct('chan_seed', {}, 'snr_db', {}, 'arm', {}, 'ok', {}, ...
             'nmse_lin', {}, 'nmse_db', {}, 'iters', {}, 'stop_reason', {}, ...
             'cost_s', {}, 'err', {});
est = complex(zeros(numel(arms), geom.Q));
for ai = 1:numel(arms)
    id = arms{ai};
    rr = R.(matlab.lang.makeValidName(id));
    if rr.ok
        est(ai,:) = rr.h_hat(:);
        nm = norm(rr.h_hat(:) - cs.h_true)^2/max(norm(cs.h_true)^2, eps);
        rec(end+1) = struct('chan_seed', seed, 'snr_db', snr, 'arm', id, ...
            'ok', true, 'nmse_lin', nm, 'nmse_db', 10*log10(nm), ...
            'iters', rr.iters, 'stop_reason', rr.stop_reason, ...
            'cost_s', rr.cost_s, 'err', '');
    else
        rec(end+1) = struct('chan_seed', seed, 'snr_db', snr, 'arm', id, ...
            'ok', false, 'nmse_lin', NaN, 'nmse_db', NaN, ...
            'iters', rr.iters, 'stop_reason', rr.stop_reason, ...
            'cost_s', rr.cost_s, 'err', rr.errmsg);
    end
end
sto = struct('chan_seed', seed, 'snr_db', snr, 'Y', cs.Y, 'h_true', cs.h_true, ...
    'est', est, 'meas_snr_db', cs.diag.measured_snr_dB);
end
