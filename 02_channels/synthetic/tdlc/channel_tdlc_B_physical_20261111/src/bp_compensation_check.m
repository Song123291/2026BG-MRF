function CK = bp_compensation_check(C, G)
% BP_COMPENSATION_CHECK  THE FIVE CHECKS OF THE PUBLIC SATELLITE DOPPLER.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% THE PUBLIC SHIFT IS THE ONE OF TR 38.811 V15.4.0 SUBCLAUSE 6.9.2
% (page 91):
%     f_d,shift = (v_sat/c) * ( R/(R+h) * cos(alpha_model) ) * f_c ,
% and the same clause states "This additional Doppler shift should be
% applied to all taps of the TDL model".
%
% THE COMPENSATION IS THE RECEIVER-SIDE ONE OF THE READ-ONLY LEO ROUND
% (wv_ntn_compensate.m): it multiplies the received signal by
%     exp(-1j*2*pi*f_hat*t)
% ON THE ABSOLUTE TIME BASE, BEFORE THE OTFS DEMODULATION, AND IT IS
% NEVER RESET PER FRAME.
%
% THE FIVE CHECKS
%   1 the common shift is applied to EVERY path EXACTLY ONCE;
%   2 the compensation is executed EXACTLY ONCE;
%   3 the phase-slope difference between the compensated and the
%     uncompensated signal equals the public shift;
%   4 changing the amount of compensation ONLY TRANSLATES the spectrum and
%     does NOT widen the frequency span between the paths;
%   5 with a stationary terminal the local Doppler is zero and the ideal
%     compensation leaves nothing behind.
%
% THE PHASE SLOPE IS MEASURED ON AN OVERSAMPLED BASEBAND SIGNAL, BECAUSE
% THE PUBLIC SHIFT ITSELF IS FAR ABOVE THE SYMBOL RATE OF THE CASES.

rows = cell(0,1);

% the oversampled baseband used for the phase-slope measurement
fs = 4e6;
Ts = 1/fs;
n = 4096;
t = (0:n-1).'*Ts;

cP1 = C.cases{2};   % P1
cP2 = C.cases{3};   % P2
f_sat_P1 = cP1.f_sat_hz;
f_sat_P2 = cP2.f_sat_hz;

% the local Dopplers of a few rays (the SHARED geometry)
fd = cP2.fd_hz;
sel = [1 5 9 13 17 21 24];
rho_sel = G.rho(sel,:);
nu_local = fd*rho_sel;                 % 7 x 20 local Dopplers

% ---- check 3 : the phase-slope difference equals the public shift --------------
g0 = exp(1j*2*pi*(nu_local(:)*t.'));            % nPaths x nSamples
common = exp(1j*2*pi*f_sat_P2*t).';              % the shift applied ONCE
g1 = g0 .* common;                               % after the public shift
g2 = g1 .* exp(-1j*2*pi*f_sat_P2*t).';           % after ONE ideal compensation

m0 = bp_phase_slope(g0, Ts);
m1 = bp_phase_slope(g1, Ts);
m2 = bp_phase_slope(g2, Ts);
diff_meas = mean(m1-m0);
e3 = abs(diff_meas-f_sat_P2);
add('CMP03','the phase-slope difference (compensated minus uncompensated) equals the public shift', ...
    sprintf('measured %.6f Hz, the reference %.6f Hz, the difference %.3e Hz', ...
        diff_meas, f_sat_P2, e3), 'the difference <= 1e-3 Hz', 1e-3, ...
    local_le(e3,1e-3));

% ---- check 1 : the shift reaches EVERY path and only once ---------------------
e1 = max(abs(m1 - (m0(:) + f_sat_P2)));
add('CMP01','the public shift is applied to every path EXACTLY ONCE', ...
    sprintf('the largest deviation of any path slope from (local + shift) = %.3e Hz over %d paths', ...
        e1, numel(m0)), '0', 1e-6, local_le(e1,1e-6));
g1b = g0 .* (common.^2);
e1b = max(abs(bp_phase_slope(g1b, Ts) - (m0(:)+f_sat_P2)));
add('CMP01b','a SECOND application of the shift would be detected (the control)', ...
    sprintf('the deviation of the twice-shifted slopes from (local + shift) = %.3f Hz', e1b), ...
    'large (the control must fail)', 0, local_ge(e1b,100));

% ---- check 2 : the compensation is executed exactly once -----------------------
e2 = max(abs(m2 - m0(:)));
add('CMP02','the ideal compensation is executed EXACTLY ONCE (the residual slope is the local one)', ...
    sprintf('the largest deviation from the local slope = %.3e Hz', e2), '0', 1e-6, ...
    local_le(e2,1e-6));
g2b = g1 .* exp(-1j*2*pi*f_sat_P2*t).' .* exp(-1j*2*pi*f_sat_P2*t).';
e2b = max(abs(bp_phase_slope(g2b,Ts) - m0(:)));
add('CMP02b','a SECOND compensation would be detected (the control)', ...
    sprintf('the deviation of the twice-compensated slopes from the local ones = %.3f Hz', e2b), ...
    'large (the control must fail)', 0, local_ge(e2b,100));

% ---- check 4 : changing the compensation only translates the spectrum --------
span_before = max(m0)-min(m0);
f_hats = [0, 0.5*f_sat_P2, f_sat_P2, 1.5*f_sat_P2];
spans = zeros(size(f_hats));
for i = 1:numel(f_hats)
    gi = g1 .* exp(-1j*2*pi*f_hats(i)*t).';
    mi = bp_phase_slope(gi, Ts);
    spans(i) = max(mi)-min(mi);
end
e4 = max(abs(spans-span_before));
add('CMP04','changing the amount of compensation only TRANSLATES the spectrum', ...
    sprintf('the span between the path slopes = %.6f Hz before, %.6f / %.6f / %.6f / %.6f Hz after', ...
        span_before, spans(1), spans(2), spans(3), spans(4)), ...
    'the span does not change', 1e-6, local_le(e4,1e-6));

% ---- check 5 : a stationary terminal leaves NOTHING behind ----------------------
nu_local_zero = 0*rho_sel(:);
g0z = exp(1j*2*pi*(nu_local_zero*t.'));
g1z = g0z .* common;
g2z = g1z .* exp(-1j*2*pi*f_sat_P2*t).';
mz2 = bp_phase_slope(g2z, Ts);
e5 = max(abs(mz2));
add('CMP05','with a stationary terminal the ideal compensation leaves a zero local Doppler', ...
    sprintf('the largest residual slope = %.3e Hz', e5), '0', 1e-6, local_le(e5,1e-6));

% ---- the size of the public shift against the grid ------------------------------
for cs = {cP1, cP2}
    c = cs{1};
    ratio = abs(c.f_sat_hz)/(c.N/2*c.dnu_hz);
    add(sprintf('CMP_GRID_%s',c.name), ...
        sprintf('the public shift of %s against the +/-%.0f Hz half grid',c.name,c.N/2*c.dnu_hz), ...
        sprintf('f_sat = %.3f Hz, the half grid = %.1f Hz, the ratio = %.3f', ...
            c.f_sat_hz, c.N/2*c.dnu_hz, ratio), ...
        'reported (the public shift is NEVER quantised onto the grid)', 0, 'NOTE');
end

CK = struct('rows',{rows}, ...
    'f_sat_P1_hz',f_sat_P1,'f_sat_P2_hz',f_sat_P2, ...
    'span_before_hz',span_before,'spans',spans, ...
    'slope_uncompensated',m0,'slope_shifted',m1,'slope_compensated',m2);

% =====================================================================
function add(id,desc,val,ref,tol,vd)
rows{end+1} = {id,desc,val,ref,tol,vd};
end
% =====================================================================
function nu = bp_phase_slope(g, Ts)
% THE DOPPLER OF EVERY PATH FROM THE LINEAR SLOPE OF ITS UNWRAPPED PHASE.
n = size(g,2);
t = (0:n-1).'*Ts;
nu = zeros(size(g,1),1);
for p = 1:size(g,1)
    ph = unwrap(angle(g(p,:))).';
    A = [t ones(n,1)];
    b = A\ph;
    nu(p) = b(1)/(2*pi);
end
end
% =====================================================================
function v = local_le(val,ref)
if val<=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_ge(val,ref)
if val>=ref, v='PASS'; else, v='FAIL'; end
end
end
