function out = aud5b_finalize()
% AUD5B_FINALIZE -- recompute the aggregation and the selection from the
% stored per-sample results, then freeze the parameters.
%
% Why: the first implementation stored the per-sample NMSE in dB and then
% took 10*log10 of its mean (a double logarithm).  The per-sample values
% and the C1..C5 criteria are unaffected; only the aggregation and hence
% the selection were wrong.  This script recomputes them correctly and
% writes the freeze.  (aud5_converge.m has been fixed as well.)
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
devdir = fullfile(root, 'dev');
paramdir = fullfile(root, 'params');
fid = fopen(fullfile(devdir, 'converge_report.txt'), 'a');
assert(fid >= 0, 'AUD5:OPEN', 'cannot append to the convergence report');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

S = load(fullfile(devdir, 'converge_results.mat'));
F = S.out;
arms = fieldnames(F.results);

pr('\n\n==================== RECOMPUTED AGGREGATION (2026-10-29 21:20) ====================\n');
pr('  (the per-sample NMSE was stored in dB and then 10*log10 of its mean was\n');
pr('   taken -- a double logarithm.  The per-sample values and the C1..C5\n');
pr('   criteria are unaffected; only the aggregation and the selection are\n');
pr('   recomputed here.  The per-sample NMSE values below are in LINEAR form.)\n\n');

F.selected = struct(); F.converged = struct(); F.bestConfig = struct();
for i = 1:numel(arms)
    a = arms{i};
    R = F.results.(a);
    for j = 1:numel(R)
        v = R{j}.nmse;
        if any(v < 0)                 % stored in dB -> convert to linear
            v = 10.^(v/10);
        end
        R{j}.nmse = v;
        R{j}.mean_db = 10*log10(mean(v));
    end
    F.results.(a) = R;
    pr('== %s ==\n', a);
    ib = 0; bestv = inf; jb = 0; bv = inf;
    for j = 1:numel(R)
        pr('   %-42s mean NMSE %8.3f dB | C1 %8.2e | C2 %8.2e | C3 %8.2e | %s\n', ...
            R{j}.cfg.tag, R{j}.mean_db, max(R{j}.c1), max(R{j}.c2), max(R{j}.c3), ...
            pf(R{j}.pass));
        if R{j}.mean_db < bv, bv = R{j}.mean_db; jb = j; end
        if R{j}.pass && R{j}.mean_db < bestv
            bestv = R{j}.mean_db; ib = j;
        end
    end
    if jb > 0
        F.bestConfig.(a) = R{jb}.cfg;    % the best DEV NMSE, converged or not
    else
        F.bestConfig.(a) = [];
    end
    if ib > 0
        F.selected.(a) = R{ib}.cfg; F.converged.(a) = true;
        pr('   -> SELECTED (converged): %s  (%.3f dB)\n', R{ib}.cfg.tag, R{ib}.mean_db);
    else
        F.selected.(a) = []; F.converged.(a) = false;
        pr('   -> NO configuration meets the convergence gate;\n');
        pr('      the best DEV NMSE configuration is %s (%.3f dB) -- it is recorded\n', ...
            R{jb}.cfg.tag, R{jb}.mean_db);
        pr('      as a DIAGNOSTIC configuration only (it is not a converged one).\n');
    end
    pr('\n');
end
F.all_converged = all(struct2array(F.converged));
F.frozen_at = datestr(now, 'yyyy-mm-dd HH:MM:SS');
F.selection_note = ['the per-sample NMSE is stored linearly; the aggregate is ' ...
    '10*log10 of its mean (the main curve convention)'];

save(fullfile(paramdir, 'frozen_params.mat'), 'F');
shaF = ep5_sha256_file(fullfile(paramdir, 'frozen_params.mat'));
pr('== the freeze (recomputed) ==\n');
pr('  frozen_params.mat sha256 : %s\n', shaF);
pr('  all five arms converged   : %s\n', pf(F.all_converged));
for i = 1:numel(arms)
    a = arms{i};
    if isempty(F.selected.(a))
        pr('  %-16s : NO CONVERGED CONFIGURATION (best DEV NMSE: %s)\n', ...
            a, F.bestConfig.(a).tag);
    else
        pr('  %-16s : %-42s\n', a, F.selected.(a).tag);
    end
end

% the per-sample table (rebuilt)
fid2 = fopen(fullfile(devdir, 'converge_samples.csv'), 'w');
fprintf(fid2, 'arm,config,chan_seed,snr_db,nmse_db,c1,c2,c3,c4,c5\n');
for i = 1:numel(arms)
    a = arms{i}; R = F.results.(a);
    for j = 1:numel(R)
        r = R{j};
        tag = strrep(r.cfg.tag, ',', ';');
        for k = 1:numel(r.nmse)
            fprintf(fid2, '%s,%s,%d,%g,%g,%g,%g,%g,%d,%d\n', a, tag, ...
                F.dev_channels(min(k,numel(F.dev_channels))), ...
                F.dev_snr(mod(k-1,numel(F.dev_snr))+1), 10*log10(r.nmse(k)), ...
                r.c1(k), r.c2(k), r.c3(k), r.c4(k), r.c5(k));
        end
    end
end
fclose(fid2);

out = F;
save(fullfile(devdir, 'converge_results.mat'), 'out');
fprintf('aud5b_finalize: all converged = %d ; sha %s\n', F.all_converged, shaF);
end

function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
