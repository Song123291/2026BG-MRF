% identity_group: EST

function [y, info] = dd_propagate(x, paths, C, opts)
%DD_PROPAGATE  Waveform propagation with an optionally time-varying path delay.
%   [y, info] = dd_propagate(x, paths, C, opts)
%
%   x      : transmitted frame, CP FIRST (the CP supplies the history that
%            the bulk delay reads), length Lx.
%   paths  : the path list from dd_paths. Fields used here:
%              delay_s    : the excess delay at the reference time t0 [s]
%              tau_dot_s  : the TOTAL delay rate of this path [s/s]
%              tau_dot_ray_s : the DIFFERENTIAL (receiver-motion) part [s/s]
%              nu_tot_hz  : the total per-path Doppler [Hz]
%              doppler_hz : the per-ray Doppler EXCLUDING the common one
%              nu_extra_hz: an extra common Doppler offset [Hz] (model B's
%                            refit parameter); zero for the physical channel
%              gain       : the complex path gain
%   C      : the round configuration (dd_config).
%   opts   : struct
%              .env_drift     logical, default true. When false the
%                             ENVELOPE is frozen at the reference time.
%              .tau_dot_sign  +1 (default) or -1: the sign of the delay
%                             rate (the controlled-variable sweep).
%              .extra_doppler logical, default false. Fault injection
%                             ONLY: adds a second, same-origin Doppler
%                             phase on top of the drifting envelope.
%              .carrier_conv  'PHYSICAL' (default) or 'UPSTREAM'.
%              .compensation  'O0' (default), 'O1' or 'O2'. THE
%                             COMPENSATION OPERATORS, DEFINED AT THE
%                             CHANNEL LEVEL:
%                               O0  nothing: the envelope's rate and the
%                                   carrier phase's rate are the SAME
%                                   (nu = -fc*tau_dot), as the physics
%                                   requires.
%                               O1  the ideal common FREQUENCY-offset
%                                   compensation: the receiver multiplies
%                                   the received signal by
%                                   exp(-j2*pi*f_sat*t), so the common
%                                   Doppler leaves the CARRIER PHASE. The
%                                   ENVELOPE keeps the full drift, so the
%                                   envelope and the carrier phase are
%                                   DELIBERATELY DECOUPLED here -- which is
%                                   precisely what a CFO compensation does,
%                                   and precisely why it cannot remove the
%                                   envelope drift.
%                               O2  the ideal common TIME-VARIATION
%                                   compensation: the common delay drift
%                                   is undone in the ENVELOPE AND in the
%                                   carrier phase, so the two stay coupled
%                                   and only the DIFFERENTIAL (per-ray)
%                                   drift is left.
%                             Because the compensation is a property of the
%                             CHANNEL, the truth and every model are
%                             generated with the SAME operator and the
%                             comparison stays symmetric.
%              .t0_s          the absolute time of absolute sample index 0
%                             of x [s]; default 0.
%              .obs_len       number of output samples; default = the
%                             useful length (the CP is not output).
%              .calibrate_eps use the upstream's Newton calibration of the
%                             fractional offset (the static case only).
%              .block         the output block size of the dynamic
%                             branch; it bounds the transient memory.
%
%   THE CARRIER PHASE IS DERIVED, NOT INDEPENDENTLY SUPPLIED
%   The physical model is
%       y_p[n] = g_p * I_x( n*Ts - tau_p(t_n) ) * exp(-j2*pi*fc*tau_p(t_n))
%   and tau_p(t) = tau_p(0) + tau_dot_p*t, so the carrier phase's rate is
%   -fc*tau_dot_p BY CONSTRUCTION. The propagator therefore computes the
%   rate from the DELAY, and a path whose declared nu_tot_hz disagrees
%   with its delay rate is treated as having the delay's rate (the
%   physical coupling wins). That is the point of the round: the carrier
%   phase and the envelope must come from ONE delay trajectory.
%
%   THE ONE EXCEPTION IS THE MODEL-B CARRIER OFFSET: paths(p).nu_extra_hz
%   is ADDED to the carrier phase's rate. It is zero for the physical
%   channel, for model A and for model C; only model B's refit sets it.
%   Without it, the refit parameter delta_nu would live in the fit only
%   and would never reach the evaluated model.
%
%   CARRIER CONVENTIONS
%   'PHYSICAL': the constant carrier factor is exp(-j2*pi*fc*tau_p(0))
%       and the ramp is derived from the effective delay rate.
%   'UPSTREAM': the constant factor is 1 and the ramp is the per-ray
%       Doppler paths(p).doppler_hz, because the upstream applies the
%       common Doppler at the transmitter (where the phase is referenced
%       to the TRANSMISSION index and travels with the sample). Used
%       only for the zero-drift compatibility check against the upstream
%       ns_propagate, which is bit-exact against it.
%
%   FRACTIONAL-OFFSET CONVENTION: the kernel needs the fractional offset
%   in [-0.5, 0.5). MATLAB's round() returns -2.5 -> -3, whose residual
%   is +0.5 and therefore OUTSIDE the convention; the residual is
%   normalised here (and the integer part moved with it) so that the
%   delay itself is unchanged.
%
%   BOUNDARIES: the read window is zero-padded outside [0, Lx-1]. The
%   zero padding of the STATIC branch is the upstream's c samples, plus
%   |n_int| more when the path arrives BEFORE the frame reference (the
%   refit of model B can ask for a negative delay offset, because the
%   best static delay for a SHRINKING drift is below the frame-start
%   delay). Zeroing the taps beyond the end and filtering a zero-padded
%   signal are the SAME operation, so the two branches agree.
%
%   MEMORY AND SHAPE: every index vector and every kernel column here is
%   a COLUMN. A ROW index vector combined with a COLUMN-indexed array
%   triggers IMPLICIT EXPANSION and silently builds an N-by-N matrix.

if nargin < 4 || isempty(opts)
    opts = struct();
end
opts = dd_default_opts(opts);

Ts  = C.waveform.ts_s;
F   = C.interp.F;
beta= C.interp.beta;
c   = (F - 1) / 2;
Lcp = C.waveform.cp_samples;
fc  = C.geom.fc_hz;

Lx = numel(x);
L  = Lx - Lcp;
if L <= 0
    error('DD:PROP:LEN', 'The sequence is shorter than the CP.');
end
if isempty(opts.obs_len)
    Lout = L;
else
    Lout = opts.obs_len;
end
if ~(isscalar(Lout) && Lout >= 1 && Lout <= L)
    error('DD:PROP:OBSLEN', 'obs_len must be a scalar in [1, %d].', L);
end

y = complex(zeros(Lout, 1));

info = struct();
info.mode = opts.mode;
info.env_drift = opts.env_drift;
info.tau_dot_sign = opts.tau_dot_sign;
info.extra_doppler = opts.extra_doppler;
info.carrier_conv = opts.carrier_conv;
info.compensation = opts.compensation;
info.t0_s = opts.t0_s;
info.Lout = Lout;
info.n_paths = numel(paths);
info.per_path = struct('delay_s',{},'tau_dot_s',{},'nu_tot_hz',{}, ...
                        'delta_tau_in_frame_s',{},'eta',{});

n_abs = Lcp + (0:Lout-1).';             % absolute sample index
t_abs = opts.t0_s + n_abs * Ts;         % absolute time of the output samples

blk = opts.block;
w   = kaiser(F, beta);
n_truncated = 0;
has_extra = isfield(paths, 'nu_extra_hz');
for p = 1:numel(paths)
    tau0    = paths(p).delay_s;
    taudot  = paths(p).tau_dot_s * opts.tau_dot_sign;
    tau_dot_ray = paths(p).tau_dot_ray_s * opts.tau_dot_sign;
    nu_tot  = paths(p).nu_tot_hz;
    extra   = 0;
    if has_extra
        extra = paths(p).nu_extra_hz;
    end

    % ---- the compensation operator, applied to the CHANNEL -------------
    % tau_dot_eff : the delay rate that the ENVELOPE sees
    % nu_use      : the carrier phase's rate, -fc*tau_dot_eff, UNLESS the
    %               operator deliberately decouples them (O1)
    if strcmp(opts.carrier_conv, 'UPSTREAM')
        % the upstream's own chain: the constant factor is 1 (the common
        % Doppler is already in x) and the ramp is the per-ray Doppler
        cph0   = 1;
        nu_use = paths(p).doppler_hz + extra;
        switch upper(opts.compensation)
            case 'O0'
                tau_dot_eff = taudot;
            case 'O1'
                tau_dot_eff = taudot;
            case 'O2'
                tau_dot_eff = tau_dot_ray;
            otherwise
                error('DD:PROP:COMP', 'Unknown compensation operator "%s".', opts.compensation);
        end
    else
        switch upper(opts.compensation)
            case 'O0'
                tau_dot_eff = taudot;
                nu_use      = -fc * taudot + extra;
            case 'O1'
                tau_dot_eff = taudot;
                nu_use      = -fc * tau_dot_ray + extra;   % the common Doppler is gone
            case 'O2'
                tau_dot_eff = tau_dot_ray;
                nu_use      = -fc * tau_dot_ray + extra;
            otherwise
                error('DD:PROP:COMP', 'Unknown compensation operator "%s".', opts.compensation);
        end
        cph0 = exp(-1j * 2*pi * fc * tau0);
    end

    if opts.env_drift
        delta = (tau0 + tau_dot_eff * t_abs) / Ts;
    else
        delta = (tau0 / Ts) * ones(size(t_abs));
    end
    n_int = round(delta);
    eps   = delta - n_int;
    % normalise the fractional offset into [-0.5, 0.5)
    adj = (eps >= 0.5);
    if any(adj)
        eps(adj)   = eps(adj) - 1;
        n_int(adj) = n_int(adj) + 1;
    end

    ph = cph0 * exp(1j * 2*pi * nu_use * t_abs);
    if opts.extra_doppler
        % FAULT INJECTION ONLY: a second, same-origin Doppler phase
        ph = ph .* exp(1j * 2*pi * nu_use * t_abs);
    end

    % ---- the envelope --------------------------------------------------
    if ~opts.env_drift
        % constant fractional offset: ONE kernel, applied by filtering.
        % The indexing mirrors the upstream ns_propagate exactly, so that
        % the zero-drift compatibility check is meaningful.
        eps0 = eps(1);
        if opts.calibrate_eps
            [k, ~] = ns_frac_delay(F, beta, eps0);
        else
            k = dd_frac_kernel(F, beta, eps0);
        end
        start0 = Lcp + c - n_int(1);
        if start0 < 0
            error('DD:PROP:RANGE', ...
                'Fractional-delay slice out of range (start=%d); the CP is too short.', start0);
        end
        % ONLY THE FIRST (start0 + Lout) INPUT SAMPLES ARE NEEDED.  The
        % kernel is FIR, so the filter's output at index i depends on the
        % input up to index i ONLY: truncating the input is EXACT (bit for
        % bit), not an approximation.  It is what makes the refit
        % affordable -- the training-window refit needs a quarter of the
        % frame, not all of it.
        need = start0 + Lout;
        nx = min(numel(x), need);
        x_ext = [x(1:nx); zeros(need - nx, 1)];
        v = filter(k, 1, x_ext);
        out = v(start0 + 1 + (0:Lout-1));
    else
        % time-varying fractional offset: the kernel is rebuilt per output
        % sample. The kernel is built one tap at a time so that the
        % transient memory stays at a few vectors of the block size.
        out = complex(zeros(Lout, 1));
        for b0 = 1:blk:Lout
            b1 = min(b0 + blk - 1, Lout);
            idx = (b0:b1).';                     % COLUMN indices
            nb = numel(idx);
            e = eps(idx);                        % COLUMN
            base = n_abs(idx) + c - n_int(idx);  % COLUMN
            for m = 0:F-1
                i0 = base - m;                      % 0-based into x
                ok = i0 >= 0 & i0 <= Lx - 1;
                v = zeros(nb, 1);
                v(ok) = x(i0(ok) + 1);
                kcol = w(m+1) * sinc((m - c) - e);  % COLUMN
                out(idx) = out(idx) + kcol .* v;
                if m == 0
                    % the read window reaches past the end of the frame
                    n_truncated = n_truncated + sum(i0 > Lx - 1);
                end
            end
        end
    end

    y = y + paths(p).gain * ph .* out;

    info.per_path(p).delay_s = tau0;
    info.per_path(p).tau_dot_s = taudot;
    info.per_path(p).tau_dot_eff_s = tau_dot_eff;
    info.per_path(p).nu_tot_hz = nu_tot;
    info.per_path(p).nu_used_hz = nu_use;
    info.per_path(p).delta_tau_in_frame_s = tau_dot_eff * (t_abs(end) - t_abs(1));
    info.per_path(p).eta = abs(tau_dot_eff) * (t_abs(end) - t_abs(1)) / (1/C.waveform.fs_hz);
end

info.n_truncated_samples = n_truncated;
info.delta_tau_common_in_frame_s = C.tau_dot_common_s * (t_abs(end) - t_abs(1));
info.eta_common = abs(C.tau_dot_common_s) * (t_abs(end) - t_abs(1)) / (1/C.waveform.fs_hz);
info.squint_hz = C.waveform.fs_hz * C.tau_dot_common_s;
info.eta_doppler_cells = abs(info.squint_hz) / C.waveform.dnu_hz;
info.T_obs_s = t_abs(end) - t_abs(1);
end

% =======================================================================
function o = dd_default_opts(o)
if ~isfield(o, 'env_drift'),     o.env_drift = true;      end
if ~isfield(o, 'tau_dot_sign'),  o.tau_dot_sign = 1;      end
if ~isfield(o, 'extra_doppler'), o.extra_doppler = false; end
if ~isfield(o, 'carrier_conv'),  o.carrier_conv = 'PHYSICAL'; end
if ~isfield(o, 'compensation'),  o.compensation = 'O0';   end
if ~isfield(o, 't0_s'),          o.t0_s = 0;              end
if ~isfield(o, 'obs_len'),       o.obs_len = [];          end
if ~isfield(o, 'calibrate_eps'), o.calibrate_eps = false; end
if ~isfield(o, 'block'),         o.block = 8192;          end
if ~isfield(o, 'mode'),          o.mode = 'CUSTOM';       end
end
