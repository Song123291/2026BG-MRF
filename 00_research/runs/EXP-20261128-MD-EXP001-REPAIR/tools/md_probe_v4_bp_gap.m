function md_probe_v4_bp_gap()
%MD_PROBE_V4_BP_GAP  V4: THE BP-VERSUS-EXACT PRIOR MARGINAL GAP, AS A
%FUNCTION OF THE OPERATING POINT.
%
% THE QUESTION.  The P0 audit recorded "the BP error on the 4x4 grid at
% eta = 0.4, kappa = 0.3 is about 2.3e-3", while the legacy round MEASURED
% a maximum gap of 6.09e-06 at kappa = 0.30.  THE TWO NUMBERS DIFFER BY
% ROUGHLY THREE ORDERS OF MAGNITUDE, AND THE REPAIR PLAN (V4) ASKS FOR THE
% EXPLANATION -- **WITHOUT CHANGING THE CONVENTION TO MAKE THEM MATCH**.
%
% THE CANDIDATE EXPLANATION (TO BE MEASURED, NOT ASSUMED): the two numbers
% are at DIFFERENT OPERATING POINTS.  The legacy round's E1 BP arm runs the
% BP on the A2 model with -2*C.eta, and THIS ROUND'S C.eta is the one of
% pi_0 = 0.1 (eta = 1.0986122886681098), whereas the P0 audit's figure
% quoted eta = 0.4 (pi_0 = 0.310026).  The BP error depends on the prior's
% marginal, so the two operating points give different gaps.
%
% THIS PROBE MEASURES THE GAP AT BOTH OPERATING POINTS, WITH THE
% PRODUCTION'S BP SETTINGS (damping 0.1, 30 iterations, tol 1e-6) AND WITH
% A TIGHTLY CONVERGED REFERENCE BP (damping 0.5, 5000 iterations, tol
% 1e-13), AND WRITES THE TABLE TO logs/v4_bp_gap.log.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), 'src'));

C = md_config();
G = md_grid(C.K, C.L);
S = md_states(G);

etapoint = [0.4, C.eta];
names = {'eta=0.4 (pi_0=0.310026, the PRODUCTION eta_init)', ...
         'eta=1.0986122886681098 (pi_0=0.1, THIS ROUND''s pi_0)'};

logf = fullfile(fileparts(here), 'logs', 'v4_bp_gap.log');
fid = fopen(logf, 'w');
fprintf(fid, 'V4: THE BP-VERSUS-EXACT PRIOR MARGINAL GAP, PER OPERATING POINT.\n');
fprintf(fid, 'THE PRODUCTION BP SETTINGS: damping 0.1, 30 iterations, tol 1e-6.\n');
fprintf(fid, 'THE REFERENCE BP: damping 0.5, 5000 iterations, tol 1e-13.\n');
fprintf(fid, 'THE EXACT MARGINAL: the flat enumeration over all 2^%d states.\n\n', G.Q);

for ie = 1:numel(etapoint)
    eta = etapoint(ie);
    fprintf(fid, '--- %s ---\n', names{ie});
    fprintf(fid, '%10s %14s %14s %14s %14s\n', 'kappa_prod', ...
        'exact_mean', 'max|BP-exact|', 'max|BPref-exact|', 'BP_final_res');
    for ik = 1:numel(C.kappa_scan)
        kap = C.kappa_scan(ik);
        b01 = 4 * kap;
        h = md_prior('h_from_eta', G, eta, kap, kap);
        M = md_moments(S, G, [h; b01; b01], '01');
        kapE = [kap * ones(G.n_nu, 1); kap * ones(G.n_tau, 1)];
        bp_prod = md_bp_ref(zeros(G.Q, 1), G.E, kapE, G.Q, ...
            -2 * eta * ones(G.Q, 1), 0.1, 30, 1e-6);
        bp_ref = md_bp_ref(zeros(G.Q, 1), G.E, kapE, G.Q, ...
            -2 * eta * ones(G.Q, 1), 0.5, 5000, 1e-13);
        d1 = max(abs(bp_prod.rho - M.marg));
        d2 = max(abs(bp_ref.rho - M.marg));
        fprintf(fid, '%10.2f %14.6f %14.6e %14.6e %14.3e\n', kap, mean(M.marg), ...
            d1, d2, bp_prod.final_res);
    end
    fprintf(fid, '\n');
end
fclose(fid);
fprintf('wrote %s\n', logf);
disp(fileread(logf));
end
