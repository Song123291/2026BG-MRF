function ep5_run_all()
% EP5_RUN_ALL -- the reproducible entry point of the EVA P<Q five-arm round.
%
% Runs, in order:
%   1. ep5_register_geometry  -- freeze + register the geometry, the arm
%                                 parameters, the seeds and the SHA-256 of
%                                 every frozen source
%   2. ep5_check_model         -- task A (physical link) and B (closure)
%   3. ep5_check_algos         -- task C (identity, degeneracy, budget, timing)
%   4. ep5_dev_tune            -- DEV parameter selection, frozen separately
%   5. ep5_register_geometry   -- re-register, now including the frozen params
%   6. the formal run          -- see below
%   7. ep5_run_formal          -- merge the slices + aggregate + write the CSV/MAT
%   8. ep5_make_figures        -- PNG / PDF / FIG
%   9. ep5_make_report         -- REPORT_ZH.md
%
% STEP 6 IS LAUNCHED FROM THE SHELL, not from here: this machine's Windows
% application-control policy blocks MATLAB's parallel-pool session DLL
% (nativesession.dll), so MATLAB's own pool cannot start.  The formal run is
% therefore split into independent processes:
%
%     bash scripts/run_formal.sh 12
%
% Each of the 12 processes runs one slice of the cases (channels are
% interleaved: slice k takes channels k, k+12, ...) and checkpoints after
% every case into results/slice_<k>.mat, so the run is resumable: re-running
% the same command skips the cases already done.  The cases are independent
% and each is fully determined by its seeds, so the split does not change
% any result.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
addpath(fullfile(root, 'scripts'));

steps = {'ep5_register_geometry', 'ep5_check_model', 'ep5_check_algos', ...
         'ep5_dev_tune', 'ep5_register_geometry'};
for i = 1:numel(steps)
    fprintf('\n========== [%d/%d] %s ==========\n', i, numel(steps), steps{i});
    t = tic();
    feval(steps{i});
    fprintf('---------- %s done in %.1f s ----------\n', steps{i}, toc(t));
end

fprintf('\n========== [6] formal run ==========\n');
fprintf(['The formal run is launched from the shell in %d independent processes:\n' ...
         '    bash scripts/run_formal.sh 12\n' ...
         'then, once the slices are done:\n' ...
         '    matlab -batch "ep5_run_formal; ep5_make_figures; ep5_make_report"\n\n'], 12);

post = {'ep5_run_formal', 'ep5_make_figures', 'ep5_make_report'};
for i = 1:numel(post)
    fprintf('\n========== [%d/%d] %s ==========\n', 6+i, 6+numel(post), post{i});
    t = tic();
    feval(post{i});
    fprintf('---------- %s done in %.1f s ----------\n', post{i}, toc(t));
end
fprintf('\nEP5 round complete.\n');
end
