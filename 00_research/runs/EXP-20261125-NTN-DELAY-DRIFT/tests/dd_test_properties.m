% identity_group: XCHK

function rows = dd_test_properties(C, outdir)
%DD_TEST_PROPERTIES  The behavioural properties of the dynamic propagator.
%   rows = dd_test_properties(C, outdir)
%
%   P1  zero-drift degeneration: the dynamic model with tau_dot = 0 must
%       coincide with the static model.
%   P2  an integer initial delay (eps = 0) must coincide with the
%       upstream's own kernel at eps = 0.
%   P3  the delay trajectory must be LINEAR in t: the tone frequency
%       measured on the first and the second half of the observation must
%       agree, and their common value must equal the analytic one.
%   P4  cross-block continuity: a continuous two-frame stream must
%       propagate as the concatenation of the two frames' propagations,
%       with the delay trajectory and the carrier phase CONTINUING across
%       the boundary.
%   P5  the drift sign sweep: the sign of the measured delay change must
%       follow the configured sign, and its magnitude must match.
%   P6  the scorer input sensitivity: a correct prediction, a zero
%       prediction and a perturbed prediction must give three different
%       and predictable answers.
%   P7  the refit's carrier offset must REACH the evaluated model: the
%       offset that dd_shift_paths writes into nu_extra_hz has to appear
%       in the propagated output as exactly that carrier ramp. Without
%       it the fitted Doppler offset would live in the fit only.
%   P8  the propagation must read only the input samples it needs: a
%       short-observation propagation has to EQUAL the corresponding slice
%       of the long one (the truncation is exact, not an approximation).

if nargin < 2 || isempty(outdir)
    outdir = '';
end
rows = cell(0, 7);

Ts  = C.waveform.ts_s;
fc  = C.geom.fc_hz;
Lcp = C.waveform.cp_samples;
taudot = C.tau_dot_common_s;
nu_tot = -fc * taudot;
f0 = 0.25 * C.prim.fs_hz;

Lfit = 16384;
Ntail = 256;
Lx = Lcp + Lfit + Ntail;
n = (0:Lx-1).';
x = exp(1j*2*pi*f0*n*Ts);

tau0 = 10.35 * Ts;
sp = dd_mkpath(tau0, taudot, nu_tot, 1);

% ---------------------------------------------------------------------
% P1: zero-drift degeneration
% ---------------------------------------------------------------------
sp0 = dd_mkpath(tau0, 0, 0, 1);
yD0 = dd_propagate(x, sp0, C, struct('env_drift', true,  'obs_len', Lfit));
yS0 = dd_propagate(x, sp0, C, struct('env_drift', false, 'obs_len', Lfit));
val = norm(yD0 - yS0) / norm(yS0);
rows = add_check(rows, 'P1', ...
    'zero drift: the dynamic model degenerates into the static model', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

% ---------------------------------------------------------------------
% P2: an integer initial delay
% ---------------------------------------------------------------------
tau_int = 8 * Ts;
sp_int = dd_mkpath(tau_int, 0, 0, 1);
y_int = dd_propagate(x, sp_int, C, struct('env_drift', true, 'obs_len', Lfit));
[k_up, ~] = ns_frac_delay(C.interp.F, C.interp.beta, 0);
y_ref = dd_reference_tone(x, C, tau_int, 0, 0, f0, k_up, Lfit);
val = norm(y_int - y_ref) / norm(y_ref);
rows = add_check(rows, 'P2', ...
    'integer initial delay: the output equals the closed form with the upstream kernel at eps = 0', ...
    val, 1e-10, 'rel', 'le', val <= 1e-10);

% ---------------------------------------------------------------------
% P3: the delay trajectory is linear in t
% ---------------------------------------------------------------------
yD = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit));
h = floor(Lfit/2);
f1 = dd_tone_freq(yD(1:h), C);
f2 = dd_tone_freq(yD(h+1:end), C);
f_exp = f0 - (f0 + fc) * taudot;
val = abs(f1 - f2) / abs(f_exp);
rows = add_check(rows, 'P3a', ...
    'the delay trajectory is linear: the tone frequency is the same on both halves', ...
    val, 1e-6, 'rel', 'le', val <= 1e-6);
val = abs(f1 - f_exp) / abs(f_exp);
rows = add_check(rows, 'P3b', ...
    'the tone frequency equals the analytic value f0-(f0+fc)*tau_dot', ...
    val, C.tol.analytic_drift_frequency_rel, 'rel', ...
    val <= C.tol.analytic_drift_frequency_rel);

% ---------------------------------------------------------------------
% P4: cross-block continuity
%
% The stream is [CP; useful_1; CP_2; useful_2]. The propagator treats
% only the FIRST Lcp samples as the CP, so its output covers useful_1,
% then CP_2, then useful_2: the second frame's useful part starts at the
% output index Lblk + Lcp, and the standalone propagation of frame 2
% must be given the time reference that makes the delay trajectory
% continue.
% ---------------------------------------------------------------------
Lblk = 8192;
Lx1 = Lcp + Lblk;
n1 = (0:Lx1-1).';
x1 = exp(1j*2*pi*f0*n1*Ts);
n2b = (0:Lx1-1).';
x2 = exp(1j*2*pi*(f0 + 1e5)*n2b*Ts);
xcat = [x1; x2];
ycat = dd_propagate(xcat, sp, C, struct('env_drift', true, 'obs_len', Lblk + Lcp + Lblk));
T_frame = Lx1 * Ts;
y2 = dd_propagate(x2, sp, C, struct('env_drift', true, 'obs_len', Lblk, 't0_s', T_frame));
ig = 64:Lblk;          % skip the leading boundary: the standalone frame
% has no access to the previous frame's samples
val = norm(ycat(Lblk + Lcp + ig) - y2(ig)) / norm(y2(ig));
rows = add_check(rows, 'P4', ...
    'cross-block continuity: the two-frame propagation equals the frame propagations continued', ...
    val, 1e-10, 'rel', 'le', val <= 1e-10);

% ---------------------------------------------------------------------
% P5: the drift sign sweep
% ---------------------------------------------------------------------
yS = dd_propagate(x, sp, C, struct('env_drift', false, 'obs_len', Lfit));
yP = dd_propagate(x, sp, C, struct('env_drift', true, 'tau_dot_sign', +1, 'obs_len', Lfit));
yN = dd_propagate(x, sp, C, struct('env_drift', true, 'tau_dot_sign', -1, 'obs_len', Lfit));
dP = dd_tone_freq(yP, C) - dd_tone_freq(yS, C);
dN = dd_tone_freq(yN, C) - dd_tone_freq(yS, C);
val = dP * dN;                 % must be negative: the two signs must oppose
rows = add_check(rows, 'P5', ...
    'the drift sign sweep: the two signs give opposite measured delay changes', ...
    val, 0, 'sign', 'lt', val < 0);
val = abs(abs(dP) - abs(f0 * taudot)) / abs(f0 * taudot);
rows = add_check(rows, 'P5b', ...
    'the magnitude of the measured delay change equals |f0*tau_dot|', ...
    val, C.tol.drift_sign_rel, 'rel', 'le', val <= C.tol.drift_sign_rel);

% ---------------------------------------------------------------------
% P6: the scorer input sensitivity
% ---------------------------------------------------------------------
y_true = yD;
y_zero = complex(zeros(Lfit, 1));
y_pert = y_true + 0.05 * y_true * exp(1j*0.7);
m_ok  = dd_metrics(y_true, y_true, C, 0);
m_z   = dd_metrics(y_true, y_zero, C, 0);
m_p   = dd_metrics(y_true, y_pert, C, 0);
v_ok = m_ok.rel_err_full;
v_z  = m_z.rel_err_full;
v_p  = m_p.rel_err_full;
ok = (v_ok < 1e-12) && (v_z > 1 - 1e-12) && (v_p > 1e-3) && (v_p < v_z - 1e-6);
val = v_p;
rows = add_check(rows, 'P6', ...
    'scorer input sensitivity: correct / zero / perturbed predictions give three distinct answers', ...
    val, 0, 'rel_err', 'compound', ok);

% ---------------------------------------------------------------------
% P7: the refit's carrier offset reaches the evaluated model
%
% The offset is deliberately LARGE (5000 Hz) so that the NEGATIVE
% CONTROL is unambiguous: over this window the ramp turns by 5.35
% cycles, so a propagator that ignores nu_extra_hz changes the output by
% O(1) and the check fails loudly.
% ---------------------------------------------------------------------
dnu_probe = 5000;
y_ref0 = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit));
sp_sh = dd_shift_paths(sp, C, 0, dnu_probe);
y_ref1 = dd_propagate(x, sp_sh, C, struct('env_drift', true, 'obs_len', Lfit));
nabs = Lcp + (0:Lfit-1).';
ramp = exp(1j*2*pi*dnu_probe*nabs*Ts);
val = norm(y_ref1 - ramp .* y_ref0) / norm(y_ref1);
rows = add_check(rows, 'P7', ...
    'the refit carrier offset reaches the evaluated model (nu_extra_hz is applied)', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

% ---------------------------------------------------------------------
% P8: the truncation of the input is exact
%
% The static branch filters only the input samples it needs.  A shorter
% observation must therefore give exactly the corresponding slice of the
% longer one.  (This is the check that pins the optimisation: without it,
% the truncation could silently change the numbers.)
% ---------------------------------------------------------------------
Lshort = 4096;
y_long  = dd_propagate(x, sp, C, struct('env_drift', false, 'obs_len', Lfit));
y_short = dd_propagate(x, sp, C, struct('env_drift', false, 'obs_len', Lshort));
val = norm(y_short - y_long(1:Lshort)) / norm(y_long(1:Lshort));
rows = add_check(rows, 'P8', ...
    'a short-observation propagation equals the slice of the long one (the input truncation is exact)', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

if ~isempty(outdir)
    if exist(outdir, 'dir') <= 0
        mkdir(outdir);
    end
    hdr = {'check_id','description','value','tolerance','unit','rule','verdict'};
    dd_write_csv(fullfile(outdir, 'property_checks.csv'), hdr, rows);
end
end

% =======================================================================
function p = dd_mkpath(tau0, taudot, nu_tot, gain)
p = struct('cluster',1,'ray',1,'delay_s',tau0,'gain',gain,'doppler_hz',nu_tot, ...
           'aoa_az_deg',0,'zoa_deg',90,'pow_w',1,'phase0',0, ...
           'tau_dot_s',taudot,'tau_dot_ray_s',0,'nu_tot_hz',nu_tot);
end

% =======================================================================
function yref = dd_reference_tone(x, C, tau0, taudot, nu_tot, f0, k, Lfit)
%DD_REFERENCE_TONE  The closed form of a single tone through one path.
Lcp = C.waveform.cp_samples;
Ts  = C.waveform.ts_s;
F   = C.interp.F;
c   = (F - 1) / 2;
mm = (0:F-1).';
Khat = sum(k .* exp(-1j*2*pi*f0*mm*Ts));
u = (0:Lfit-1).';
nabs = Lcp + u;
t_u = nabs * Ts;
n_int = round((tau0 + taudot*t_u) / Ts);
yref = exp(-1j*2*pi*C.geom.fc_hz*tau0) .* exp(1j*2*pi*nu_tot*t_u) .* ...
       exp(1j*2*pi*f0*nabs*Ts) .* exp(1j*2*pi*f0*(c - n_int)*Ts) * Khat;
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
