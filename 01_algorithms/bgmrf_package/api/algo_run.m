function out = algo_run(arm_key, Y, A, sigma2, overrides)
% ALGO_RUN -- THE UNIFORM DISPATCHER OF THE PACKAGE.
%
% IDENTITY: BGMRF_ALGO_PACKAGE_20261113
%
%   out = algo_run(arm_key, Y, A, sigma2)
%   out = algo_run(arm_key, Y, A, sigma2, overrides)   % overrides: a struct
%
% THE OUTPUT IS NORMALISED SO THAT EVERY ARM LOOKS THE SAME:
%   out.h_hat        Q x 1 complex (the estimate)
%   out.iters        the outer iterations actually used
%   out.stop_reason  the arm's own stop reason
%   out.cost         the wall clock in seconds
%   out.identity     the arm's own identity string
%   out.status       'ok' | 'error'
%   out.error_id     the MATLAB error identifier ('' when ok)
%   out.error_msg    the MATLAB error message ('' when ok)
%   out.cfg          the configuration that was actually used
%   out.raw          the arm's own struct (untouched)
%
% AN ERROR IN ONE ARM NEVER ABORTS THE CALLER: THE ERROR IS CAUGHT AND
% RECORDED IN out.status / out.error_id. THIS IS THE PACKAGE'S FAILURE
% POLICY -- A FAILED ARM MUST BE VISIBLE, NOT SILENTLY SKIPPED.
%
% **CAVEAT ON out.error_id**: THE FROZEN BG+MRF MODULE
% (uamp_bgmrf_eq13_bg_ctrl567_local.m) USES TWO-ARGUMENT ASSERTS (AN ID AND
% NO MESSAGE), SO WHEN ONE OF THOSE FIRES MATLAB THROWS
% 'MATLAB:error:missingMessageArgument' AND **THE REAL ASSERTION ID IS LOST**
% (REGISTERED DEFECT A1 D-07). WHEN out.error_id IS THAT VALUE, READ
% out.error_msg INSTEAD OF out.error_id.

if nargin < 5 || isempty(overrides), overrides = struct(); end

arms = algo_arms();
idx = find(strcmp({arms.key}, arm_key), 1);
if isempty(idx)
    out = struct('h_hat', [], 'iters', 0, 'stop_reason', 'unknown-arm', ...
        'cost', 0, 'identity', '', 'status', 'error', ...
        'error_id', 'PKG:UNKNOWN_ARM', ...
        'error_msg', sprintf('no arm is registered under the key "%s"', arm_key), ...
        'cfg', struct(), 'raw', struct());
    return;
end
a = arms(idx);

cfg = a.cfg;
if ~isempty(fieldnames(overrides))
    f = fieldnames(overrides);
    for k = 1:numel(f)
        cfg.(f{k}) = overrides.(f{k});
    end
end

out = struct('h_hat', [], 'iters', 0, 'stop_reason', '', 'cost', 0, ...
    'identity', '', 'status', 'error', 'error_id', '', 'error_msg', '', ...
    'cfg', cfg, 'raw', struct());
try
    r = feval(a.impl, Y, A, sigma2, cfg);
    out.raw = r;
    out.h_hat = r.h_hat;
    if isfield(r, 'iters'),        out.iters = r.iters; end
    if isfield(r, 'stop_reason'),  out.stop_reason = r.stop_reason; end
    if isfield(r, 'cost'),         out.cost = r.cost; end
    if isfield(r, 'algorithm_version'), out.identity = r.algorithm_version; end
    if isfield(r, 'identity'),     out.identity = r.identity; end
    out.status = 'ok';
    if ~(isnumeric(out.h_hat) && ~isempty(out.h_hat) && all(isfinite(out.h_hat(:))))
        out.status = 'degraded';
        out.error_id = 'PKG:NONFINITE_ESTIMATE';
        out.error_msg = 'the arm returned a non-finite or empty estimate';
    end
catch e
    out.status = 'error';
    out.error_id = e.identifier;
    out.error_msg = e.message;
end
end
