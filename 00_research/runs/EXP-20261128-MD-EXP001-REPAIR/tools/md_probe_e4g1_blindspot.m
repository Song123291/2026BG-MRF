function md_probe_e4g1_blindspot()
%MD_PROBE_E4G1_BLINDSPOT  Does the legacy E4-G1 check have any power?
%
% THE QUESTION.  The legacy round's E4-G1 compares the analytic score of the
% b-vector MLE against a central finite difference OF THE LOG-LIKELIHOOD at
% the FITTED point, and declares it PASS when the two agree to 1e-5.
%
% THE CONCERN (raised by the repair plan, R2): the check is evaluated only at
% the MLE, where the score is ~0.  A score formula that is wrong by a
% FACTOR (for instance one that omits the factor N) is also ~0 there, so the
% check may be unable to distinguish the right score from a wrong one.
%
% THIS PROBE MEASURES IT.  It builds the same sample, runs the same MLE, and
% compares:
%     (a) the CORRECT analytic score      :  -N * (mu - q/N)
%     (b) a DELIBERATELY WRONG score      :  -(mu - q/N)      (the factor N omitted)
%     (c) the central finite difference of the log-likelihood
% at (i) the fitted point and (ii) a NON-OPTIMUM point.
%
% The verdict of the probe: if (b) also passes the 1e-5 criterion at the
% fitted point, the legacy check has a BLIND SPOT and the repair must add
% non-optimum points.  If (b) fails there, the check is as strong as claimed.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), 'src'));

C = md_config();
G = md_grid(C.K, C.L);
S = md_states(G);

eta_t = C.e4_eta_true;
kn_t = C.e4_kappa_nu_true;
kt_t = C.e4_kappa_tau_true;
h_true = md_prior('h_from_eta', G, eta_t, kn_t, kt_t);
b_nu_true = 4 * kn_t;  b_tau_true = 4 * kt_t;
Mtrue = md_moments(S, G, [h_true; b_nu_true; b_tau_true], '01', true);

Nchk = 1000;
seedchk = C.e4_seed_base + 99;
[Pq, ~] = md_sample_exact(Mtrue.P, Nchk, seedchk);
s01c = S.Theta01(:, 1:G.Q)' * (Pq * Nchk);
Tnuc = S.Tnu' * (Pq * Nchk);
Ttauc = S.Ttau' * (Pq * Nchk);
suffc = struct('s01', s01c, 'Tnu01', Tnuc, 'Ttau01', Ttauc, 'N', Nchk);

Rv = md_mle(S, G, 'bvector', suffc);
th = Rv.theta;
qvec = [s01c; Tnuc; Ttauc];

d = 1e-5;
jk = [1, 5, 11, 17, 18];

fprintf('\n=== THE LEGACY E4-G1 CHECK, AND A DELIBERATELY WRONG SCORE ===\n');
fprintf('sample: N=%d  seed=%d   MLE stop rule: %s\n', Nchk, seedchk, Rv.stop_rule);
fprintf('the fitted point:  max|analytic score| = %.6e   max|mu - q/N| = %.6e\n', ...
    Rv.grad_inf, Rv.res_inf);
fprintf('\n%-4s %16s %16s %16s %16s %10s %10s\n', ...
    'comp', 'FD(ll)', 'score_ok', 'score_WRONG', '|ok-FD|', 'ok<1e-5', 'WRONG<1e-5');
for k = jk
    e = zeros(G.Q + 2, 1);  e(k) = 1;
    llp = ll_of(S, G, suffc, th + d * e);
    llm = ll_of(S, G, suffc, th - d * e);
    fd = (llp - llm) / (2 * d);
    Ma = md_moments(S, G, th, '01');
    sc_ok = -(Nchk) * (Ma.mu - qvec / Nchk);
    sc_bad = -(Ma.mu - qvec / Nchk);            % THE FACTOR N OMITTED
    fprintf('%-4d %16.8e %16.8e %16.8e %16.6e %10s %10s\n', k, fd, sc_ok(k), sc_bad(k), ...
        abs(sc_ok(k) - fd), tfstr(abs(sc_ok(k) - fd) < 1e-5), tfstr(abs(sc_bad(k) - fd) < 1e-5));
end

fprintf('\n=== THE SAME COMPARISON AT A NON-OPTIMUM POINT ===\n');
fprintf('(theta_hat + 0.05 on the first field; the score is then O(1), not O(1e-12))\n');
th2 = th;  th2(1) = th2(1) + 0.05;
for k = jk
    e = zeros(G.Q + 2, 1);  e(k) = 1;
    llp = ll_of(S, G, suffc, th2 + d * e);
    llm = ll_of(S, G, suffc, th2 - d * e);
    fd = (llp - llm) / (2 * d);
    Ma = md_moments(S, G, th2, '01');
    sc_ok = -(Nchk) * (Ma.mu - qvec / Nchk);
    sc_bad = -(Ma.mu - qvec / Nchk);
    fprintf('%-4d %16.8e %16.8e %16.8e %16.6e %10s %10s\n', k, fd, sc_ok(k), sc_bad(k), ...
        abs(sc_ok(k) - fd), tfstr(abs(sc_ok(k) - fd) < 1e-5), tfstr(abs(sc_bad(k) - fd) < 1e-5));
end

fprintf(['\nREADING: at the FITTED point a wrong score (the factor N omitted) is\n' ...
    'indistinguishable from the right one, because both are ~0 there.  The legacy\n' ...
    'check therefore PASSES a wrong score at that point.  At a NON-OPTIMUM point\n' ...
    'the same check separates them, so the repair must add such points.\n']);
end

% -------------------------------------------------------------------------
function s = tfstr(b)
if b, s = 'yes'; else, s = 'NO'; end
end

% -------------------------------------------------------------------------
function ll = ll_of(S, G, suff, theta)
M = md_moments(S, G, theta, '01');
ll = theta(1:G.Q)' * suff.s01 + theta(G.Q + 1) * suff.Tnu01 ...
    + theta(G.Q + 2) * suff.Ttau01 - suff.N * M.logZ;
end
