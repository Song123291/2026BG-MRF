% identity_group: XCHK

function rows = dd_test_boundaries(C, outdir)
%DD_TEST_BOUNDARIES  The boundary checks: CP, truncation, filter transient.
%   rows = dd_test_boundaries(C, outdir)
%
%   B1  the CP must cover the read window for BOTH drift signs and for
%       the registered configuration: no read may fall before sample 0.
%   B2  the upstream's CP criterion must still hold once the in-frame
%       delay change is added to the budget:
%           delta_max + (F-1)/2 + |delta_tau_in_frame| <= L_cp
%   B3  the end truncation (the read window running past the end of the
%       frame) must be CONFINED to the last samples: away from the end
%       the output must not change when a tail is appended.
%   B4  the guard region must be able to separate a drift effect from a
%       boundary effect: the drift must be visible AFTER the guard, the
%       guard must not inflate the error, and the boundary's share must
%       not dominate.
%
%   B3 and B4 use the BROADBAND OTFS waveform, because a single tone is
%   almost insensitive to an envelope shift and would hide the very
%   effect the boundary has to be separated from.
%
%   The point of B1..B4 is to make sure a boundary artefact cannot be
%   reported as a drift effect.

if nargin < 2 || isempty(outdir)
    outdir = '';
end
rows = cell(0, 7);

Ts  = C.waveform.ts_s;
Lcp = C.waveform.cp_samples;
F   = C.interp.F;
c   = (F - 1) / 2;
guard = C.metrics_cfg.guard_samples;

[paths, pinfo] = dd_paths(C, C.seeds.dev_channel_base);
Lfit = 16384;
Ntail = 256;
Lx = Lcp + Lfit + Ntail;

% the broadband probe: the OTFS waveform, plus a tail so that the
% observation window is free of the end truncation
[tx, ~] = dd_make_waveform(C, C.seeds.dev_channel_base + 90001);
if numel(tx) < Lx
    tx = [tx; zeros(Lx - numel(tx), 1)];
end
tx = tx(1:Lx);
tx = [tx; zeros(Ntail, 1)];

% ---------------------------------------------------------------------
% B1: the CP covers the read window, for both drift signs
%
% NOTE: the accumulator starts at +Inf. Starting it at 0 would make the
% minimum always 0 and the check would be VACUOUS.
% ---------------------------------------------------------------------
worst = Inf;
for sg = [+1, -1]
    for p = 1:numel(paths)
        t0 = Lcp * Ts;
        delta0 = (paths(p).delay_s + sg*paths(p).tau_dot_s*t0) / Ts;
        n_int = round(delta0);
        min_read = Lcp + c - n_int - (F - 1);
        worst = min(worst, min_read);
    end
end
val = worst;
rows = add_check(rows, 'B1', ...
    'the CP covers the read window: the earliest read index is not negative', ...
    val, 0, 'samples', 'ge', val >= 0);

% ---------------------------------------------------------------------
% B2: the CP criterion with the in-frame delay change
% ---------------------------------------------------------------------
dtau_in_frame = abs(C.tau_dot_common_s) * C.prim.T_obs_s / Ts;   % in samples
budget = pinfo.max_delay_samples + c + dtau_in_frame;
val = budget;
rows = add_check(rows, 'B2', ...
    'the CP criterion with the in-frame delay change holds', ...
    val, Lcp, 'samples', 'le', val <= Lcp);

val = 0;
for ds = [C.up.scenario.ds_percentile_low, C.up.scenario.ds_percentile_high]
    [~, i2] = dd_paths(C, C.seeds.dev_channel_base, [], ds);
    b2 = i2.max_delay_samples + c + dtau_in_frame;
    val = max(val, b2);
end
rows = add_check(rows, 'B2b', ...
    'the CP criterion holds for the DS sensitivity points too', ...
    val, Lcp, 'samples', 'le', val <= Lcp);

% ---------------------------------------------------------------------
% B3: the end truncation is confined to the end of the frame
% ---------------------------------------------------------------------
y_tail   = dd_propagate(tx, paths, C, struct('env_drift', true, 'obs_len', Lfit));
x_notail = tx(1:Lcp+Lfit);
y_notail = dd_propagate(x_notail, paths, C, struct('env_drift', true, 'obs_len', Lfit));
d = y_notail - y_tail;
ig = 1:(Lfit - 512);
val = norm(d(ig)) / norm(y_tail(ig));
rows = add_check(rows, 'B3', ...
    'the end truncation does not change the output away from the end of the frame', ...
    val, 1e-10, 'rel', 'le', val <= 1e-10);

ntail_aff = sum(abs(d) > 0);
val = ntail_aff;
rows = add_check(rows, 'B3b', ...
    'the number of output samples affected by the end truncation', ...
    val, 512, 'samples', 'le', val <= 512);

% ---------------------------------------------------------------------
% B4: the guard separates the drift effect from the boundary effect
% ---------------------------------------------------------------------
yS = dd_propagate(x_notail, paths, C, struct('env_drift', false, 'obs_len', Lfit));
m_full  = dd_metrics(y_notail, yS, C, 0);
m_guard = dd_metrics(y_notail, yS, C, guard);

val = m_guard.rel_err_guard;
rows = add_check(rows, 'B4a', ...
    'the drift is visible after the guard', ...
    val, 1e-6, 'rel', 'gt', val > 1e-6);

val = m_guard.rel_err_guard / max(m_full.rel_err_full, eps);
rows = add_check(rows, 'B4b', ...
    'the guard does not inflate the error', ...
    val, 1.0, 'ratio', 'le', val <= 1.0);

val = 1 - m_guard.rel_err_guard / max(m_full.rel_err_full, eps);
rows = add_check(rows, 'B4c', ...
    'the boundary share of the error does not dominate', ...
    val, 0.5, 'share', 'lt', val < 0.5);

if ~isempty(outdir)
    if exist(outdir, 'dir') <= 0
        mkdir(outdir);
    end
    hdr = {'check_id','description','value','tolerance','unit','rule','verdict'};
    dd_write_csv(fullfile(outdir, 'boundary_checks.csv'), hdr, rows);
end
end

% =======================================================================
function rows = add_check(rows, id, desc, val, tol, unit, rule, ok)
if nargin < 8 || isempty(ok)
    ok = (val <= tol);
end
if ok
    verdict = 'PASS';
else
    verdict = 'FAIL';
end
rows(end+1, :) = {id, desc, val, tol, unit, rule, verdict}; %#ok<AGROW>
end
