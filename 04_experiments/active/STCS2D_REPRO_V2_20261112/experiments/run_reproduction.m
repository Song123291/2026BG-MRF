function run_reproduction(stage)
%RUN_REPRODUCTION  The unified entry point of the V2 reproduction.
%
%   stage = 'validation'  the correctness gate (V1..V8); NOTHING else may run
%                          before it passes
%           'fig4'        the Fig.4 rebuild (iteration trajectories + the
%                          independent state-evolution prediction)
%           'fig5'        the Fig.5 rebuild (dev set and validation set)
%           'figures'     the comparison figures and the pointwise tables
%           'all'         validation -> fig4 -> fig5 -> figures
%
%   Outputs (results\):
%     fig5_dev_samples.csv / fig5_val_samples.csv   per-sample linear NMSE
%     fig4_dev_traj.csv                            the iteration trajectories
%     fig5_pointwise_error.csv                     the deviation from the
%                                                  published figure, per point
%     validation\RESULTS.md                        the gate
if nargin < 1, stage = 'all'; end
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root,'src'));
addpath(fullfile(root,'experiments'));
addpath(fullfile(root,'validation'));
outdir = fullfile(root,'results');
if ~exist(outdir,'dir'), mkdir(outdir); end
t0 = tic;

switch lower(stage)
    case 'validation'
        run_validation();
    case 'fig4'
        run_fig4(struct('nchan',10,'seed',20261112,'outdir',outdir,'tag','dev'));
        run_fig4(struct('nchan',10,'seed',20261199,'outdir',outdir,'tag','val'));
    case 'fig5'
        % the DEVELOPMENT set (used for any tuning) and the VALIDATION set
        % (never used for tuning) -- different seeds, disjoint channels.
        run_fig5(struct('nchan',20,'seed',20261112,'outdir',outdir,'tag','dev'));
        run_fig5(struct('nchan',20,'seed',20261199,'outdir',outdir,'tag','val'));
    case 'figures'
        make_figures(root, outdir);
    case 'all'
        run_validation();
        run_fig4(struct('nchan',10,'seed',20261112,'outdir',outdir,'tag','dev'));
        run_fig4(struct('nchan',10,'seed',20261199,'outdir',outdir,'tag','val'));
        run_fig5(struct('nchan',20,'seed',20261112,'outdir',outdir,'tag','dev'));
        run_fig5(struct('nchan',20,'seed',20261199,'outdir',outdir,'tag','val'));
        make_figures(root, outdir);
    otherwise
        error('STCS:STAGE','unknown stage %s', stage);
end
fprintf('\n[run_reproduction] stage %s finished in %.1f s\n', stage, toc(t0));
end
