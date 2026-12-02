% identity_group: EST

function Cv = dd_variant(C, M, obs_fraction, ref_time, tau_dot_sign)
%DD_VARIANT  A configuration variant for one controlled-variable point.
%   Cv = dd_variant(C, M, obs_fraction, ref_time, tau_dot_sign)
%
%   M              : the delay-FFT / subcarrier count (the bandwidth is
%                    B = M*df). empty keeps the current M.
%   obs_fraction   : the fraction of the useful frame the receiver
%                    observes. 1.0 keeps the whole frame.
%   ref_time       : 'frame_start' (default) or 'frame_centre'. The
%                    reference time is the instant at which the delay
%                    trajectory takes its tabulated value; the frame
%                    centre places the trajectory symmetrically.
%   tau_dot_sign   : +1 (default) or -1, the sign of the delay rate.
%
%   The variant changes the WAVEFORM and the OBSERVATION only. The
%   channel's physical parameters (geometry, carrier, speeds) are NOT
%   changed: only the way the receiver samples them.

if nargin < 1 || isempty(C), error('DD:VAR:C', 'C is required.'); end
if nargin < 2, M = []; end
if nargin < 3 || isempty(obs_fraction), obs_fraction = 1.0; end
if nargin < 4 || isempty(ref_time), ref_time = 'frame_start'; end
if nargin < 5 || isempty(tau_dot_sign), tau_dot_sign = 1; end

Cv = C;
df = C.waveform.df_hz;
N  = C.waveform.N;
Lcp = C.waveform.cp_samples;

if ~isempty(M) && M ~= C.waveform.M
    Cv.waveform.M = M;
    Cv.waveform.fs_hz = M * df;
    Cv.waveform.ts_s = 1 / (M * df);
    Cv.waveform.dtau_s = 1 / (M * df);
    Cv.waveform.useful_samples = M * N;
    Cv.waveform.useful_time_s = N / df;
    Cv.prim.M = M;
    Cv.prim.fs_hz = M * df;
    Cv.prim.ts_s = 1 / (M * df);
    Cv.prim.dtau_s = 1 / (M * df);
    Cv.prim.useful_samples = M * N;
    Cv.prim.T_obs_s = N / df;
    Cv.prim.delta_tau_in_frame_s = C.tau_dot_common_s * Cv.prim.T_obs_s;
    Cv.prim.eta_delay_cells = abs(C.tau_dot_common_s) * Cv.prim.T_obs_s / Cv.prim.dtau_s;
    Cv.prim.squint_hz = Cv.prim.fs_hz * C.tau_dot_common_s;
    Cv.prim.eta_doppler_cells = abs(Cv.prim.squint_hz) / Cv.prim.dnu_hz;
end

Cv.obs_fraction = obs_fraction;
Cv.obs_len = max(1, round(obs_fraction * Cv.waveform.useful_samples));

switch upper(ref_time)
    case 'FRAME_START'
        Cv.t0_s = 0;
    case 'FRAME_CENTRE'
        Cv.t0_s = -(Lcp + Cv.waveform.useful_samples/2) * Cv.waveform.ts_s;
    otherwise
        error('DD:VAR:REF', 'Unknown reference time "%s".', ref_time);
end
Cv.tau_dot_sign = tau_dot_sign;
end
