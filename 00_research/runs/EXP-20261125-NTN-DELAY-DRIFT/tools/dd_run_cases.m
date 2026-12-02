% identity_group: ORCH

function dd_run_cases(round_dir)
%DD_RUN_CASES  Stage C: the controlled impact experiment.
%   dd_run_cases(round_dir)
%
%   For every case of the case matrix the round registers, under the
%   SAME dynamic channel truth and the SAME transmitted signal:
%
%     model A          the static model: the delay frozen at the
%                      reference time, the carrier phase carrying the
%                      full per-path Doppler.
%     model B_train    model A with its static parameters refit on a
%                      TRAINING window (the first quarter of the
%                      observation) -- the honest receiver.
%     model B_oracle   model A with its static parameters refit on the
%                      WHOLE observation -- the best case for the static
%                      family ON THE SEARCHED GRID (NOT a rigorous lower
%                      bound: a static model outside the grid could do
%                      better). Registered for the PRIMARY group only.
%     model C          the dynamic model with known dynamic parameters
%                      (the ORACLE reference).
%
%   under the three compensation operators (see dd_propagate) and in the
%   two compensation domains ('channel' and 'signal'; see dd_run_one).
%
%   The channel-operator error is measured on an INDEPENDENT probe: the
%   impulse response (the delay-axis pilot), not the observation itself.
%   It is registered for the PRIMARY group only (the cost of a dynamic
%   propagation on that probe is the same as on the observation).
%
%   The table is written INCREMENTALLY (after every case), so that a
%   failure late in the matrix does not discard the earlier cases; a
%   re-run then resumes from the delivered table.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));

maxNumCompThreads(6);

C = dd_config(round_dir);
ident = dd_identity(round_dir);
cases = dd_case_matrix(C);

outdir = fullfile(round_dir, 'results');
if exist(outdir, 'dir') <= 0
    mkdir(outdir);
end
resfile = fullfile(outdir, 'per_case.csv');

hdr = {'case_id','group','seed','v_ue_kmh','ds_s','model','compensation','comp_domain', ...
       'M','N','df_hz','fs_hz','obs_fraction','obs_len','tau_dot_sign', ...
       'ref_time','snr_db','n_paths','max_delay_samples', ...
       'eta_delay_cells','eta_doppler_cells','squint_hz','delta_tau_common_in_frame_s', ...
       'rel_err_full','rel_err_guard','snr_err_guard_db','rel_err_operator_impulse', ...
       'fit_delta_c_samples','fit_delta_nu_hz','fit_gain_abs','fit_rel_err','fit_n_prop', ...
       'fit_len','fit_window','noise_power_before','noise_power_after','noise_power_ratio', ...
       'wall_s','status','identity'};

% ---- the delivered table, if any --------------------------------------
old_ids = {};
old_rows = cell(0, size(hdr, 2));
if exist(resfile, 'file') == 2
    old = dd_read_csv(resfile);
    if isfield(old, 'identity') && numel(old.identity) == numel(cases) && ...
            all(strcmp(old.identity(:), ident.identity))
        fprintf('stage C: the delivered results carry the current identity and all %d cases; reusing them\n', numel(cases));
        return;
    end
    if isfield(old, 'identity') && ~isempty(old.identity) && ...
            strcmp(old.identity{1}, ident.identity)
        old_ids = old.case_id;
        for j = 1:size(hdr, 2)
            old_rows(:,j) = {old.(matlab.lang.makeValidName(hdr{j}))};
        end
        fprintf('stage C: the delivered results carry the current identity but only %d rows; resuming\n', ...
            numel(old_ids));
    else
        fprintf('stage C: the delivered results do not match the current identity; rebuilding them\n');
    end
end

rows = cell(0, size(hdr, 2));
nfail = 0;
t_all = tic();

for ic = 1:numel(cases)
    cs = cases(ic);
    idx = find(strcmp(old_ids, cs.id));
    if ~isempty(idx)
        rows = [rows; old_rows(idx, :)]; %#ok<AGROW>
        fprintf('case %3d/%3d %-18s reused from the delivered table\n', ic, numel(cases), cs.id);
        continue;
    end
    t0 = tic();
    try
        r = dd_run_one(C, cs, ident);
        if size(r,2) ~= size(hdr,2)
            error('DD:RUN:NCOL', ...
                'the row has %d fields but the header has %d; the table would be corrupt', ...
                size(r,2), size(hdr,2));
        end
        rows = [rows; r]; %#ok<AGROW>
        dd_write_csv(resfile, hdr, rows);
        fprintf('case %3d/%3d %-18s %6.1f s\n', ic, numel(cases), cs.id, toc(t0));
    catch ME
        nfail = nfail + 1;
        fprintf('case %3d/%3d %-18s FAILED: %s\n', ic, numel(cases), cs.id, ME.message);
        % a failure must never be silent: the reason is written to a file
        fidf = fopen(fullfile(round_dir, 'logs', 'run_failures.txt'), 'a', 'n', 'UTF-8');
        if fidf >= 0
            fprintf(fidf, '%s: %s\n', cs.id, getReport(ME, 'extended', 'hyperlinks', 'off'));
            fclose(fidf);
        end
        bad = cell(1, size(hdr, 2));
        bad{1} = cs.id; bad{2} = cs.group; bad{3} = cs.seed;
        bad{size(hdr,2)} = ident.identity;
        bad{size(hdr,2)-1} = 'FAILED';
        rows = [rows; bad]; %#ok<AGROW>
        dd_write_csv(resfile, hdr, rows);
    end
end

fprintf('stage C complete: %d rows (%d cases failed), %.1f s\n', ...
    size(rows,1), nfail, toc(t_all));
if nfail > 0
    warning('DD:RUN:FAILURES', '%d case(s) FAILED.', nfail);
end
end
