function cs = ep5_case(C, geom, tx, A, pg, coeff, y_clean, snr_db, noise_seed, do_residual)
% EP5_CASE -- assemble the shared inputs of ONE (channel, SNR) case.
%
%   The five arms are compared on the SAME observation, the SAME dictionary
%   and the SAME noise realisation: the case builder produces them once and
%   every arm consumes them unchanged.
%
%   NOISE (task): added in the TIME domain, variance sigma2 = 10^(-SNR/10)
%   per time sample (pilot symbol power 1 is the reference).  The receiver
%   chain is unitary, so the same variance holds per observed DD cell and the
%   estimator receives tau_w = sigma2 (L = 1, no historical averaging).
%
%   The truth is produced here and used ONLY for scoring: it is never handed
%   to any solver.
%
%   2026-10-29
if nargin < 10, do_residual = false; end

ns = C.ns;
cs = struct();
cs.snr_db    = snr_db;
cs.sigma2    = C.sigma2_of(snr_db);
cs.noise_seed = noise_seed;
cs.chan_seed  = [];

% ------------------------------------------------------------------ noise --
rs = RandStream('mt19937ar', 'Seed', noise_seed);
n = sqrt(cs.sigma2/2) * (randn(rs, ns, 1) + 1i*randn(rs, ns, 1));
assert(mean(abs(n).^2) > 0);

y = y_clean + n;

% ------------------------------------------------------ receiver transform --
Ydd       = ep5_otfs_rx(y, C);
Ydd_clean = ep5_otfs_rx(y_clean, C);
cs.Y       = Ydd(geom.obsIndex);        % P x 1  (noisy observation)
cs.Y_clean = Ydd_clean(geom.obsIndex);  % P x 1  (clean observation)

% -------------------------------------------------------------- truth ------
h = ep5_truth(pg, coeff, geom.cand_k, ns);
cs.h_true = h;                         % Q x 1, lag-fastest (scoring only)

% ------------------------------------------------------------ diagnostics ---
cs.diag = struct();
cs.diag.pilot_frame_power = mean(abs(tx).^2);                 % time domain
cs.diag.clean_obs_power  = mean(abs(cs.Y_clean).^2);
cs.diag.noisy_obs_power  = mean(abs(cs.Y).^2);
cs.diag.emp_noise_power  = mean(abs(cs.Y - cs.Y_clean).^2);
% measured received SNR (clean reference / actual noise variance).  It is
% RECORDED, never mixed with the nominal pilot-referenced SNR.
cs.diag.measured_snr_dB  = 10*log10(cs.diag.clean_obs_power / cs.sigma2);
cs.diag.emp_noise_over_sigma2 = cs.diag.emp_noise_power / cs.sigma2;
cs.diag.truth_power      = sum(abs(cs.h_true).^2);

% ------------------------------------------- model closure (optional) -------
% e = y_clean - A*h_true at the observed cells.  The time-domain form of the
% same residual is computed as well, which cross-checks the dictionary path
% against the physical path.
cs.res = struct();
if do_residual
    G = fft(pg*coeff, [], 1);
    mask = false(ns,1); mask(mod(geom.cand_k, ns)+1) = true;
    g = ifft(G .* mask, [], 1);
    nf = size(g, 2);
    y_model = complex(zeros(ns,1));
    for l = 0:nf-1
        if l == 0, d = tx; else, d = [zeros(l,1); tx(1:end-l)]; end
        y_model = y_model + g(:,l+1).*d;
    end
    e_time = y_clean - y_model;
    e_obs  = cs.Y_clean - A*cs.h_true;
    e_rx   = ep5_otfs_rx(e_time, C); e_rx = e_rx(geom.obsIndex);
    cs.res.e_time_power    = mean(abs(e_time).^2);
    cs.res.e_obs_power     = mean(abs(e_obs).^2);
    cs.res.e_obs_rel       = cs.res.e_obs_power / cs.diag.clean_obs_power;
    cs.res.e_obs_over_s2_30= cs.res.e_obs_power / C.sigma2_30dB;
    cs.res.dd_vs_rx_rel    = norm(e_obs - e_rx) / max(norm(e_obs), eps);
end
end
