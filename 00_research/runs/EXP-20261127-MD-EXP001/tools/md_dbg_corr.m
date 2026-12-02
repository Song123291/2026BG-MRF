function md_dbg_corr()
% A scratch probe: which statistic is the P0 audit's "corr_tau"? (development)
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
S = md_states(G);
pi0 = 0.1;
eta = md_prior('eta_from_pi0', pi0);

% the audit's A2 column (production convention, b = 4*kappa):
%   k_prod   mean marg    corr_tau
%    0.05    0.079830   1.729e-03
%    0.10    0.062726   2.482e-03
%    0.15    0.048719   2.613e-03
%    0.20    0.037555   2.407e-03
%    0.30    0.022095   1.681e-03
%    0.45    0.010009   7.909e-04
%    0.60    0.004646   3.377e-04
audit_corr = [0, NaN, 1.729e-03, 2.482e-03, 2.613e-03, 2.407e-03, 1.681e-03, 7.909e-04, 3.377e-04];
klist = [0, 0.05, 0.10, 0.15, 0.20, 0.30, 0.45, 0.60];

for conv = 1:2
    if conv == 1, fac = 4; nm = 'b = 4*kappa (production)'; else, fac = 1; nm = 'b = kappa'; end
    fprintf('\n=== %s ===\n', nm);
    fprintf(' k_prod  mean_marg   meanCov   sumCov   maxCov   E[p11]-mbar^2   audit_corr   ratio(meanCov/audit)\n');
    for ik = 1:8
        kap = klist(ik);
        b = fac * kap;
        h = md_prior('h_from_eta', G, eta, kap, kap);
        M = md_moments(S, G, [h; b; b], '01');
        itau = (G.n_nu + 1):(G.n_nu + G.n_tau);
        ctau = M.cov01(itau);
        mm = mean(M.marg);
        e_p11_m2 = mean(M.p11_01(itau)) - mm ^ 2;
        fprintf('  %.2f   %.6f  %.4e  %.4e  %.4e  %.4e   %.4e   %8.3f\n', ...
            kap, mm, mean(ctau), sum(ctau), max(ctau), e_p11_m2, audit_corr(ik), ...
            mean(ctau) / audit_corr(ik));
    end
end
end
