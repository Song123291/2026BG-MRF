% identity_group: EST

function [best, trace] = dd_fit_static(y_truth_comp, x, paths, C, opts)
%DD_FIT_STATIC  Refit the STATIC model's parameters against the truth.
%   [best, trace] = dd_fit_static(y_truth_comp, x, paths, C, opts)
%
%   Model B is model A with its static parameters refit. The refit space
%   is the low-dimensional COMMON parameter set
%       delta_c   : a common delay offset [samples]
%       delta_nu  : a common Doppler offset [Hz]
%       g_c       : a common complex gain (closed-form optimum)
%
%   y_truth_comp : the COMPENSATED truth over the fit window. The model is
%       propagated with the SAME compensation operator (opts.compensation),
%       so the comparison is made in one common domain and the operator
%       never has to be applied to a signal that does not contain the
%       drift it is designed to undo.
%
%   INFORMATION USED: the SAME received waveform the model is evaluated
%   on. Model B is therefore an ORACLE refit: its residual is the
%   SMALLEST error the static family reaches ON THE SEARCHED GRID.
%   Because the search space is a low-dimensional grid, a static
%   model with parameters OUTSIDE the grid could do better, so this
%   residual is NOT a rigorous lower bound on the unavoidable static
%   error: it is the GRID-RESTRICTED best of the family.
%
%   OBJECTIVE: the normalised waveform error || g_c*P - T || / || T ||,
%   with P the compensated prediction and T the compensated truth.
%
%   SOLVER: for every delta_c on the grid the static model is propagated
%   ONCE; the delta_nu sweep is then cheap because a common Doppler
%   offset is a pure phase ramp on the output, so it can be applied after
%   the propagation. The ramp vectors are PRECOMPUTED once for the whole
%   grid: recomputing a 131072-sample exponential for each of the
%   ~1000 (delta_c, delta_nu) pairs dominated the fit's cost.
%
%   THIS IS NOT a global optimum over all static models. It is a grid
%   solution in a low-dimensional space and must not be reported as one.

if nargin < 5 || isempty(opts), opts = struct(); end

if ~isfield(opts, 'fit_len'),        opts.fit_len = [];         end
if ~isfield(opts, 'dc_grid'),        opts.dc_grid = [];         end
if ~isfield(opts, 'dnu_grid'),       opts.dnu_grid = [];        end
if ~isfield(opts, 'refine'),         opts.refine = true;        end
if ~isfield(opts, 'verbose'),        opts.verbose = false;      end
if ~isfield(opts, 'env_drift'),      opts.env_drift = false;    end
if ~isfield(opts, 'tau_dot_sign'),   opts.tau_dot_sign = 1;     end
if ~isfield(opts, 'compensation'),   opts.compensation = 'O0';  end
if ~isfield(opts, 'refine_dc_span'), opts.refine_dc_span = 0.5; end
if ~isfield(opts, 'refine_dc_step'),opts.refine_dc_step = 0.0625; end
if ~isfield(opts, 'refine_dnu_span'),opts.refine_dnu_span = 5;  end
if ~isfield(opts, 'refine_dnu_step'),opts.refine_dnu_step = 0.625; end

L = numel(y_truth_comp);
Lfit = opts.fit_len;
if isempty(Lfit) || Lfit > L, Lfit = L; end
if isempty(opts.dc_grid),  opts.dc_grid  = -4:0.5:4; end
if isempty(opts.dnu_grid), opts.dnu_grid = -40:5:40; end

Ts  = C.waveform.ts_s;
Lcp = C.waveform.cp_samples;
t_fit = (Lcp + (0:Lfit-1).') * Ts;
T = y_truth_comp(1:Lfit);
Tnorm = max(norm(T), eps);

prop_opts = struct('env_drift', opts.env_drift, 'tau_dot_sign', opts.tau_dot_sign, ...
                    'obs_len', Lfit, 'mode', 'STATIC', ...
                    'compensation', opts.compensation);

best = struct('delta_c_samples', 0, 'delta_nu_hz', 0, 'gain', 1, 'rel_err', Inf, ...
               'n_prop', 0);
trace = cell(0, 7);

% ---- sweep 1: the coarse grid -----------------------------------------
[best, trace, nprop] = sweep(best, trace, opts, C, x, paths, T, Tnorm, t_fit, ...
                              prop_opts, 1);

% ---- sweep 2: the refinement around the best --------------------------
if opts.refine
    dc2 = (best.delta_c_samples - opts.refine_dc_span):opts.refine_dc_step: ...
          (best.delta_c_samples + opts.refine_dc_span);
    dn2 = (best.delta_nu_hz - opts.refine_dnu_span):opts.refine_dnu_step: ...
          (best.delta_nu_hz + opts.refine_dnu_span);
    o2 = opts; o2.dc_grid = dc2; o2.dnu_grid = dn2;
    [best, trace, nprop2] = sweep(best, trace, o2, C, x, paths, T, Tnorm, t_fit, ...
                                  prop_opts, 2);
    nprop = nprop + nprop2;
end

best.n_prop = nprop;
best.fit_len = Lfit;
best.compensation = opts.compensation;
best.note = ['a grid plus refinement solution in the low-dimensional ' ...
             '(delta_c, delta_nu, g_c) space; NOT a global optimum'];
end

% =======================================================================
function [best, trace, nprop] = sweep(best, trace, opts, C, x, paths, T, Tnorm, ...
                                      t_fit, prop_opts, sweep_id)
nprop = 0;
Ts = C.waveform.ts_s;

% the phase ramps are precomputed ONCE for the whole delta_nu grid
ramp = cell(numel(opts.dnu_grid), 1);
for j = 1:numel(opts.dnu_grid)
    ramp{j} = exp(1j * 2*pi * opts.dnu_grid(j) * t_fit);
end

for idc = 1:numel(opts.dc_grid)
    dc = opts.dc_grid(idc);
    p_mod = paths;
    for p = 1:numel(p_mod)
        p_mod(p).delay_s = p_mod(p).delay_s + dc * Ts;
    end
    y_pred = dd_propagate(x, p_mod, C, prop_opts);
    nprop = nprop + 1;

    for idn = 1:numel(opts.dnu_grid)
        dn = opts.dnu_grid(idn);
        P = y_pred .* ramp{idn};
        den = sum(abs(P).^2);
        if den <= 0
            continue;
        end
        g = (P' * T) / den;          % the optimal common complex gain
        err = norm(g * P - T) / Tnorm;
        trace(end+1, :) = {sweep_id, dc, dn, abs(g), angle(g), err, nprop}; %#ok<AGROW>
        if err < best.rel_err
            best.rel_err = err;
            best.delta_c_samples = dc;
            best.delta_nu_hz = dn;
            best.gain = g;
        end
    end
    if opts.verbose
        fprintf('  fit sweep %d: dc = %+8.4f  best err = %.6e\n', sweep_id, dc, best.rel_err);
    end
end
end
