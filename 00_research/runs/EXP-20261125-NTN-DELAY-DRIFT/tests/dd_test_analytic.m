% identity_group: XCHK

function rows = dd_test_analytic(C, outdir)
%DD_TEST_ANALYTIC  Independent analytic verification of the propagator.
%   rows = dd_test_analytic(C, outdir)
%
%   Every reference here is DERIVED ANALYTICALLY, not from another call
%   to the production propagator:
%
%   A1  single tone, zero drift, single path: the output must equal the
%       closed form  g * exp(-j2*pi*fc*tau0) * exp(j2*pi*nu*t)
%                       * exp(j2*pi*f0*nabs*Ts) * exp(j2*pi*f0*(c-n_int)*Ts)
%                       * Khat(f0)
%       to machine precision.
%   A2  the same with a NON-ZERO delay rate: the carrier phase's rate is
%       DERIVED from the delay rate (nu = -fc*tau_dot), so the closed
%       form uses that derived rate. This checks the coupling.
%   A3  single tone, drifting: the measured output frequency must equal
%       f0 - (f0+fc)*tau_dot.
%   A4  a comb of tones, drifting: the measured output frequency shift
%       must be nu_tot - f0*tau_dot, i.e. the SLOPE against f0 must be
%       -tau_dot. THIS IS THE DOPPLER SQUINT MEASUREMENT: the wideband
%       consequence of the delay drift, measured directly from the
%       waveform.
%   A5  multi-path superposition: the sum of the single-path outputs
%       equals the multi-path output.
%   A6  zero-drift compatibility with the upstream ns_propagate.
%   A7  the upstream's fraction-delay calibration residual bound.
%
%   The rows are returned AND written to outdir/analytic_checks.csv.

if nargin < 2 || isempty(outdir)
    outdir = '';
end
rows = cell(0, 7);

Ts  = C.waveform.ts_s;
fc  = C.geom.fc_hz;
F   = C.interp.F;
c   = (F - 1) / 2;
Lcp = C.waveform.cp_samples;

% ---------------------------------------------------------------------
% A1 / A2: the closed form, zero drift and a non-zero delay rate
% ---------------------------------------------------------------------
for id = {'A1', 'A2'}
    if strcmp(id{1}, 'A1')
        taudot = 0;
    else
        taudot = -3000 / fc;      % a consistent path: nu = -fc*tau_dot
    end
    nu_tot = -fc * taudot;
    Lfit = 8192;
    Ntail = 256;
    Lx = Lcp + Lfit + Ntail;
    n = (0:Lx-1).';
    f0 = 0.25 * C.prim.fs_hz;
    x = exp(1j*2*pi*f0*n*Ts);

    tau0 = 10.35 * Ts;
    sp = dd_mkpath(tau0, taudot, nu_tot, 1);
    y = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit));

    % the reference: the filter's frequency response at f0, computed
    % directly from the tap definition (NOT by calling dd_frac_kernel)
    u = (0:Lfit-1).';
    nabs = Lcp + u;
    t_u = nabs * Ts;
    n_int = round((tau0 + taudot*t_u) / Ts);
    epsv  = (tau0 + taudot*t_u) / Ts - n_int;
    w  = kaiser(F, C.interp.beta);
    mm = (0:F-1).';
    Kmat = zeros(F, Lfit);
    for mi = 1:F
        Kmat(mi, :) = w(mi) * sinc(mm(mi) - c - epsv.');   % F-by-Lfit, no expansion
    end
    Khat = sum(Kmat .* exp(-1j*2*pi*f0*mm*Ts), 1).';    % COLUMN: a row here
    % would expand against the column factors below into an Lfit-by-Lfit
    % matrix (1 GB per evaluation).

    yref = exp(-1j*2*pi*fc*tau0) .* exp(1j*2*pi*nu_tot*t_u) .* ...
           exp(1j*2*pi*f0*nabs*Ts) .* exp(1j*2*pi*f0*(c - n_int)*Ts) .* Khat;

    val = norm(y - yref) / norm(yref);
    rows = add_check(rows, id{1}, ...
        'single tone: the output equals the closed form with the phase derived from the delay rate', ...
        val, 1e-10, 'rel', 'le', val <= 1e-10);
end

% ---------------------------------------------------------------------
% A3 / A4: the frequency measurement
% ---------------------------------------------------------------------
taudot = C.tau_dot_common_s;
nu_tot = -fc * taudot;
Lfit  = 16384;
Ntail = 256;
Lx = Lcp + Lfit + Ntail;
n = (0:Lx-1).';
tau0 = 10.35 * Ts;
sp = dd_mkpath(tau0, taudot, nu_tot, 1);
f0 = 0.25 * C.prim.fs_hz;

% A3: one tone
x = exp(1j*2*pi*f0*n*Ts);
y = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit));
f_meas = dd_tone_freq(y, C);
f_exp  = f0 - (f0 + fc) * taudot;
val = abs(f_meas - f_exp) / abs(f_exp);
rows = add_check(rows, 'A3', ...
    'drifting single tone: the output frequency equals f0-(f0+fc)*tau_dot', ...
    val, 1e-8, 'rel', 'le', val <= 1e-8);

% A4: a comb of tones -> the Doppler squint slope
fk = ((0.05:0.05:0.45) * C.prim.fs_hz).';
nfrq = numel(fk);
f_meas = zeros(nfrq, 1);
for k = 1:nfrq
    xk = exp(1j*2*pi*fk(k)*n*Ts);
    yk = dd_propagate(xk, sp, C, struct('env_drift', true, 'obs_len', Lfit));
    f_meas(k) = dd_tone_freq(yk, C);
end
df = f_meas - fk;                       % the frequency shift
pfit = polyfit(fk, df, 1);
slope_meas = pfit(1);
slope_exp  = -taudot;
val = abs(slope_meas - slope_exp) / abs(slope_exp);
rows = add_check(rows, 'A4a', ...
    'comb of tones: the Doppler squint slope against f0 equals -tau_dot', ...
    val, 1e-3, 'rel', 'le', val <= 1e-3);

squint_meas = -slope_meas * C.prim.fs_hz;
squint_exp  = -slope_exp  * C.prim.fs_hz;
val = abs(squint_meas - squint_exp) / abs(squint_exp);
rows = add_check(rows, 'A4b', ...
    'comb of tones: the full-band Doppler squint equals B*tau_dot', ...
    val, 1e-3, 'rel', 'le', val <= 1e-3);

inter = pfit(2);
val = abs(inter - nu_tot) / abs(nu_tot);
rows = add_check(rows, 'A4c', ...
    'comb of tones: the intercept of the frequency shift is the per-path Doppler', ...
    val, 1e-3, 'rel', 'le', val <= 1e-3);

eta_measured = abs(squint_meas) / C.prim.dnu_hz;
eta_config   = C.prim.eta_delay_cells;
val = abs(eta_measured - eta_config) / eta_config;
rows = add_check(rows, 'A4d', ...
    'the Doppler squint in cells equals the delay drift eta in cells', ...
    val, 1e-3, 'rel', 'le', val <= 1e-3);

% ---------------------------------------------------------------------
% A5: multi-path superposition
% ---------------------------------------------------------------------
Lfit = 4096;
Ntail = 256;
Lx = Lcp + Lfit + Ntail;
n = (0:Lx-1).';
x = exp(1j*2*pi*0.25*C.prim.fs_hz*n*Ts);
p3 = [dd_mkpath(3.25*Ts, taudot, nu_tot, 0.6+0.2j), ...
      dd_mkpath(7.80*Ts, taudot, nu_tot, -0.4+0.5j), ...
      dd_mkpath(0.50*Ts, taudot, nu_tot, 0.9-0.3j)];
ymulti = dd_propagate(x, p3, C, struct('env_drift', true, 'obs_len', Lfit));
ysum = complex(zeros(Lfit, 1));
for i = 1:numel(p3)
    ysum = ysum + dd_propagate(x, p3(i), C, struct('env_drift', true, 'obs_len', Lfit));
end
val = norm(ymulti - ysum) / norm(ymulti);
rows = add_check(rows, 'A5', ...
    'multi-path superposition: the joint propagation equals the sum of the single paths', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

% ---------------------------------------------------------------------
% A6: zero-drift compatibility with the upstream ns_propagate
%
% The frame carries NO tail here, so that this round's static branch
% (which mirrors the upstream's x_ext padding and slicing exactly) and
% the upstream see the SAME end boundary and the comparison is not
% contaminated by the end truncation.
% ---------------------------------------------------------------------
[upaths, ~] = dd_paths(C, C.seeds.dev_channel_base);
Lfit = 4096;
Lx = Lcp + Lfit;
n = (0:Lx-1).';
x = exp(1j*2*pi*0.25*C.prim.fs_hz*n*Ts);

Cfo = C.up.common.f_sat_hz;
x_cfo = ns_apply_cfo(x, Cfo, +1, C.up);
y_up = ns_propagate(x_cfo, upaths, C.up);
y_up = y_up(Lcp+1:end);

opts = struct('env_drift', false, 'carrier_conv', 'UPSTREAM', ...
              'obs_len', Lfit, 'calibrate_eps', true);
y_me = dd_propagate(x_cfo, upaths, C, opts);
nmin = min(numel(y_up), numel(y_me));
val = norm(y_up(1:nmin) - y_me(1:nmin)) / norm(y_up(1:nmin));
rows = add_check(rows, 'A6a', ...
    'zero drift: this round''s static model reproduces the upstream ns_propagate', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

opts2 = opts; opts2.calibrate_eps = false;
y_me2 = dd_propagate(x_cfo, upaths, C, opts2);
val2 = norm(y_up(1:nmin) - y_me2(1:nmin)) / norm(y_up(1:nmin));
rows = add_check(rows, 'A6b', ...
    'zero drift: without the Newton calibration the difference is the upstream calibration residual', ...
    val2, 5e-3, 'rel', 'le', val2 <= 5e-3);

% ---------------------------------------------------------------------
% A7: the upstream calibration residual bound over the whole eps range
% ---------------------------------------------------------------------
eps_grid = -0.5:0.001:0.499;
res = zeros(numel(eps_grid), 1);
for i = 1:numel(eps_grid)
    [~, ki] = ns_frac_delay(F, C.interp.beta, eps_grid(i));
    res(i) = ki.delay_residual_samples;
end
res_max = max(abs(res));
val = res_max;
rows = add_check(rows, 'A7', ...
    'the upstream Newton calibration residual over the whole eps range', ...
    val, 0.01, 'samples', 'le', val <= 0.01);

if ~isempty(outdir)
    if exist(outdir, 'dir') <= 0
        mkdir(outdir);
    end
    hdr = {'check_id','description','value','tolerance','unit','rule','verdict'};
    dd_write_csv(fullfile(outdir, 'analytic_checks.csv'), hdr, rows);
end
end

% =======================================================================
function p = dd_mkpath(tau0, taudot, nu_tot, gain)
p = struct('cluster',1,'ray',1,'delay_s',tau0,'gain',gain,'doppler_hz',nu_tot, ...
           'aoa_az_deg',0,'zoa_deg',90,'pow_w',1,'phase0',0, ...
           'tau_dot_s',taudot,'tau_dot_ray_s',taudot,'nu_tot_hz',nu_tot);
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
