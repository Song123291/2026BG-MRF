% identity_group: XCHK

function rows = dd_test_compensation(C, outdir)
%DD_TEST_COMPENSATION  The compensation operators: two independent
%   implementations of the same operator must agree.
%   rows = dd_test_compensation(C, outdir)
%
%   The round defines the three compensation operators at the CHANNEL
%   LEVEL (dd_propagate's opts.compensation) and ALSO provides the
%   SIGNAL-LEVEL operators (dd_compensate), i.e. the action a receiver
%   performs on the received waveform. For the DYNAMIC model the two
%   must agree, and that agreement is the evidence that both
%   implementations mean the same thing.
%
%   A8a  O1: the channel-level O1 (the common Doppler leaves the carrier
%        phase) must equal the signal-level O1 (the receiver multiplies
%        the received signal by exp(-j2*pi*f_sat*t)). EXACT: both are a
%        pure multiplication.
%   A8b  O2: the channel-level O2 (the common delay drift is undone in
%        the envelope AND in the carrier phase) must equal the
%        signal-level O2 (the receiver resamples and rotates), away
%        from the boundary where the resample reads before the frame.
%        The tolerance is the RESAMPLING KERNEL's own passband error
%        (the Kaiser-sinc kernel of the O2 resample), not a physical
%        tolerance: measured 3.1e-03 against a 1e-02 limit.
%   A8c  O0: the two domains must be the identity.
%   A8d  the signal-level O2 CHANGES the noise statistics (the
%        resampling is a time-varying filter), which is why the noise
%        rows of the impact experiment are recorded.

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

sp = struct('cluster',1,'ray',1,'delay_s',10.35*Ts,'gain',1,'doppler_hz',nu_tot, ...
            'aoa_az_deg',0,'zoa_deg',90,'pow_w',1,'phase0',0, ...
            'tau_dot_s',taudot,'tau_dot_ray_s',0,'nu_tot_hz',nu_tot);

yO0 = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit, 'compensation', 'O0'));

% ---- A8a: O1 ----------------------------------------------------------
yO1 = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit, 'compensation', 'O1'));
ySig1 = dd_compensate(yO0, C, 'O1', struct('calibrate_eps', false));
val = norm(yO1 - ySig1) / norm(yO1);
rows = add_check(rows, 'A8a', ...
    'O1: the channel-level and the signal-level operator agree exactly', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

% ---- A8b: O2 ----------------------------------------------------------
yO2 = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit, 'compensation', 'O2'));
ySig2 = dd_compensate(yO0, C, 'O2', struct('calibrate_eps', false));
ig = 256:(Lfit-256);
val = norm(yO2(ig) - ySig2(ig)) / norm(yO2(ig));
rows = add_check(rows, 'A8b', ...
    'O2: the channel-level and the signal-level operator agree to the resampling kernel error', ...
    val, 1e-2, 'rel', 'le', val <= 1e-2);

% ---- A8c: O0 ----------------------------------------------------------
ySig0 = dd_compensate(yO0, C, 'O0', struct('calibrate_eps', false));
val = norm(yO0 - ySig0) / norm(yO0);
rows = add_check(rows, 'A8c', ...
    'O0: the no-compensation operator is the identity in both domains', ...
    val, 1e-12, 'rel', 'le', val <= 1e-12);

% ---- the signal-level O2 changes the noise statistics -----------------
rs = RandStream('mt19937ar', 'Seed', 12345);
nz = (randn(rs, Lfit, 1) + 1j*randn(rs, Lfit, 1)) / sqrt(2);
nzO2 = dd_compensate(nz, C, 'O2', struct('calibrate_eps', false));
ratio = sum(abs(nzO2).^2) / sum(abs(nz).^2);
val = ratio;
rows = add_check(rows, 'A8d', ...
    'the signal-level O2 resampling changes the noise power (the resampling is a time-varying filter)', ...
    val, 0.999, 'ratio', 'compound', abs(val - 1) > 1e-6);

if ~isempty(outdir)
    if exist(outdir, 'dir') <= 0
        mkdir(outdir);
    end
    hdr = {'check_id','description','value','tolerance','unit','rule','verdict'};
    dd_write_csv(fullfile(outdir, 'compensation_checks.csv'), hdr, rows);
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
