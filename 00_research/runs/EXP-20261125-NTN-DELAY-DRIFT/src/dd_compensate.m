% identity_group: EST

function [y_out, info] = dd_compensate(y, C, op, opts)
%DD_COMPENSATE  The three compensation operators of the round.
%   [y_out, info] = dd_compensate(y, C, op, opts)
%
%   y   : the received signal over the USEFUL part of the frame
%         (the CP is not included), length L.
%   op  : 'O0'  no common compensation (identity)
%         'O1'  ideal common FREQUENCY-offset compensation
%         'O2'  ideal common TIME-VARIATION compensation
%
%   THE THREE OPERATORS (see docs/MODEL_CONTRACT_ZH.md Sec. 5.3)
%
%   O0: y_out = y.
%
%   O1: y_out = y .* exp(-j2*pi*f_sat*n_abs*Ts)
%       with n_abs = Lcp + (0:L-1) the ABSOLUTE sample index (the same
%       index the upstream ns_apply_cfo uses for both the transmitter
%       application and the receiver compensation).
%       It cancels the carrier-phase part of the common Doppler, NARROWBAND
%       (at the carrier). It leaves the common ENVELOPE drift, the common
%       Doppler SQUINT across the band, the per-ray Doppler and the
%       per-ray envelope drift.
%
%   O2: y_out = exp(+j2*pi*fc*Delta_c(t)) .* I_y( t + Delta_c(t) )
%       with Delta_c(t) = tau_dot_common * t, the common delay change.
%       The resampling undoes the common ENVELOPE drift and the phase
%       factor undoes the common CARRIER phase; together they undo the
%       common drift completely, so only the DIFFERENTIAL (per-ray) drift
%       is left.
%
%   All three are applied IDENTICALLY to the truth and to every model's
%   prediction, so that the comparison is of the channel models and not
%   of the operators.

if nargin < 4 || isempty(opts)
    opts = struct();
end
if ~isfield(opts, 'calibrate_eps'), opts.calibrate_eps = false; end

Ts  = C.waveform.ts_s;
Lcp = C.waveform.cp_samples;
fc  = C.geom.fc_hz;
f_sat = C.geom.f_sat_hz;
F    = C.interp.F;
beta = C.interp.beta;

L = numel(y);
n_abs = Lcp + (0:L-1).';
t_abs = n_abs * Ts;

info = struct();
info.op = op;

switch upper(op)
    case 'O0'
        y_out = y;
        info.note = 'identity: no common compensation';

    case 'O1'
        y_out = y .* exp(-1j * 2*pi * f_sat * n_abs * Ts);
        info.note = ['ideal common frequency-offset compensation: the carrier-phase ' ...
                     'part of the common Doppler is cancelled narrowbandly'];

    case 'O2'
        dtau_c = C.tau_dot_common_s * t_abs;          % the common delay change
        shift = dtau_c / Ts;                          % in samples
        y_shift = dd_resample(y, shift, F, beta, opts.calibrate_eps);
        y_out = exp(1j * 2*pi * fc * dtau_c) .* y_shift;
        info.note = ['ideal common time-variation compensation: the common ' ...
                     'envelope drift and the common carrier phase are both undone'];
        info.delta_c_in_frame_s = dtau_c(end) - dtau_c(1);
        info.eta_common = abs(dtau_c(end) - dtau_c(1)) / (1 / C.waveform.fs_hz);

    otherwise
        error('DD:COMP:OP', 'Unknown compensation operator "%s".', op);
end

info.n_out = numel(y_out);
info.n_finite = sum(isfinite(real(y_out)) & isfinite(imag(y_out)));
end
