function md_dbg_dscale()
% A scratch probe: reproduce the P0 auditor's D-arm table under BOTH
% coupling conventions (development only).
%
% The audit section 3.4 prints, for the 4x4 grid at pi_0 = 0.1:
%   k_prod   maxerr  iters   h min      h max   P(1,1)_tau   corr_tau
%   0.00  7.77e-16     0  -2.19722  -2.19722  0.01000000   1.908e-17
%   0.05  1.53e-16     3  -2.21759  -2.20741  0.01041152   4.115e-04
%   0.10  1.98e-15     3  -2.23869  -2.21796  0.01083621   8.362e-04
%   0.15  6.71e-14     3  -2.26054  -2.22888  0.01127429   1.274e-03
%   0.20  2.22e-16     4  -2.28316  -2.24019  0.01172598   1.726e-03
%   0.30  2.78e-16     4  -2.33079  -2.26400  0.01267113   2.671e-03
%   0.45  1.80e-16     4  -2.40846  -2.30281  0.01419698   4.197e-03
%   0.60  5.38e-14     4  -2.49409  -2.34552  0.01585961   5.860e-03
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
S = md_states(G);
pi0 = 0.1;
kap = [0 0.05 0.10 0.15 0.20 0.30 0.45 0.60];

for conv = 1:2
    if conv == 1
        fprintf('\n=== CONVENTION A: 0/1 coupling b = kappa (the auditor''s numbers?) ===\n');
        fac = 1;
    else
        fprintf('\n=== CONVENTION B: 0/1 coupling b = 4*kappa (production scale) ===\n');
        fac = 4;
    end
    fprintf(' k_prod   maxerr    iters     h min      h max   P(1,1)_tau    corr_tau\n');
    for i = 1:numel(kap)
        b = fac * kap(i);
        R = md_match(S, G, pi0 * ones(G.Q, 1), b, b, struct('tol', 1e-12));
        M = md_moments(S, G, [R.h; b; b], '01');
        itau = (G.n_nu + 1):(G.n_nu + G.n_tau);
        p11tau = mean(M.p11_01(itau));
        fprintf('  %.2f  %.3e  %5d  %9.5f %9.5f  %.8f  %.3e\n', kap(i), R.maxerr, R.iter, ...
            min(R.h), max(R.h), p11tau, p11tau - pi0 ^ 2);
    end
end
end
