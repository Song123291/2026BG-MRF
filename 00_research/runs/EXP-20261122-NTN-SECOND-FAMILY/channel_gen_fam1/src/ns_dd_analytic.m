% identity_group: EST

function [h_c, h_i, Hp] = ns_dd_analytic(paths, cfg)
%NS_DD_ANALYTIC  Analytic delay-Doppler response from the per-ray parameters.
%   [h_c, h_i, Hp] = ns_dd_analytic(paths, cfg)
%
%   For ray p the delay-Doppler transfer-function contribution is
%       H_p[l,k] = g_p * K_p(omega_k) * exp(-1j*2*pi*( l*nu_p/dnu + k*delta_p*M*df ))
%   with omega_k = 2*pi*k/M the delay-axis frequency of the DD grid and
%   K_p the frequency response of the fractional-delay FIR that the
%   implementation actually uses.
%
%   h_c = ifft2(sum_p H_p)  : the COHERENT DD impulse response of one
%         realisation (the random initial phases make the rays add with
%         their actual phases) -- this is what the waveform measurement
%         must reproduce.
%   h_i = sqrt(sum_p |ifft2(H_p)|^2) : the INCOHERENT DD power profile,
%         i.e. the expectation over the random initial phases (the
%         "expected power" panel).
%
%   The measured response (ns_dd_response) is compared against h_c.

M = cfg.waveform.M;
N = cfg.waveform.N;
dnu = cfg.waveform.dnu_hz;
df  = cfg.waveform.df_hz;
Ts  = cfg.waveform.ts_s;
F   = cfg.chan.F;
beta = cfg.chan.beta;
c   = (F-1)/2;          % the fractional-delay filter's bulk delay

k_idx = (0:M-1);
omega_k = 2*pi*k_idx/M;
l_idx = (0:N-1);

Hp = complex(zeros(N, M, numel(paths)));
h_i2 = zeros(N, M);

for p = 1:numel(paths)
    delta = paths(p).delay_s / Ts;
    n_int = floor(delta + 0.5);
    eps   = delta - n_int;
    if eps < -0.5
        eps = eps + 1;  n_int = n_int - 1;
    end
    k = ns_frac_delay(F, beta, eps);
    % The filter's own DTFT already carries the delay phase (its group
    % delay is c + eps). The bulk delay c is removed by reading the
    % filter output c - n_int samples earlier, which multiplies the
    % response by exp(+1j*omega*(c - n_int)) and leaves the realised path
    % delay at n_int + eps samples.
    Kdel = zeros(1, M);
    mm = (0:F-1).';
    for q = 1:M
        wq = omega_k(q);
        Kdel(q) = sum(k .* exp(-1j*wq*mm)) * exp(1j*wq*(c - n_int));
    end
    % Doppler: the SFFT over the symbol index puts the path at the cell
    % l_p = nu/dnu, i.e. the factor is exp(-1j*2*pi*l*l_p/N) with
    % l_p/N = nu/df.
    dop_phase   = exp(-1j*2*pi*l_idx(:)*(paths(p).doppler_hz/df));   % N-by-1
    Hp(:,:,p) = paths(p).gain * Kdel(:).' .* dop_phase;
    h_i2 = h_i2 + abs(ifft2(Hp(:,:,p))).^2;
end

h_c = ifft2(sum(Hp, 3));
h_i = sqrt(h_i2);
end
