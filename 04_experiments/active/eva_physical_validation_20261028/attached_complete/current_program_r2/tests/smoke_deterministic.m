% SMOKE_DETERMINISTIC — minimal zero-rng smoke for the packaged chain (GAMP rev).
% Builds ONE fixed closed-form instance (Q=102: E4 graph node ids are 1..102,
% so Q<102 is rejected by UBS13:GRAPH_ILLEGAL — Q=6 from the brief is not
% feasible for fun2; recorded in B_BUILD_NOTES), runs fun1 (GMD-GAMP-SBL) and
% fun2 with the minimum legal budget (1 outer iteration each), and asserts ONLY:
%   finite outputs + correct dimensions + legal iteration counts
%   + arm-1 engine identity (GAMP, no UAMP-chain reference).
% NO numeric regression tolerances (those belong to the regression round).
% ZERO rng: no rng() call anywhere; inputs are explicit closed-form.
%
% Run: matlab -batch "run('current_program_r2/tests/smoke_deterministic.m')"

restoredefaultpath;
tp = fileparts(mfilename('fullpath'));    % .../current_program_r2/tests
sp = fileparts(tp);                       % .../current_program_r2
run(fullfile(sp, 'setup_current_program.m'));

% ---------- fixed closed-form instance (no rng) ----------
Q = 102; P = 102; L = 4;
[Qidx, Pidx] = meshgrid(0:Q-1, 0:P-1);          % both P x Q
A = exp(1i*2*pi*mod(Qidx.*Pidx, Q)/Q) / sqrt(Q); % deterministic unitary-modulus
h0 = zeros(Q, 1); h0(1:6) = 1/sqrt(6);           % fixed sparse closed-form vector
Y = (A*h0) * ones(1, L);                         % deterministic, noiseless
sigma2 = 0.5;                                    % fixed positive variance

assert(all(isfinite(A(:))) && all(isfinite(Y(:))) && isscalar(sigma2) && ...
    sigma2 > 0, 'SMOKE:INPUT', 'closed-form input invalid');

% ---------- arm identity: arm 1 must be the GAMP engine ----------
eng = arm_identity_v2r1('engines');
assert(strcmp(eng{1}, 'GAMP') && all(strcmp(eng(2:5), 'UAMP')), 'SMOKE:ENGINE', ...
    'arm 1 must be GAMP and arms 2-5 UAMP');

% ---------- fun1 (GMD-GAMP-SBL): 1 outer iteration ----------
cfg1 = struct('Tmax', 1);
r1 = fun1_gmd_gamp_sbl_v2(Y, A, sigma2, cfg1);
assert(isequal(size(r1.h_hat), [Q 1]), 'SMOKE:F1_DIM', ...
    'fun1 h_hat must be %d x 1', Q);
assert(all(isfinite(r1.h_hat(:))), 'SMOKE:F1_FINITE', ...
    'fun1 h_hat not finite');
assert(isfinite(r1.cost) && isreal(r1.cost) && r1.cost >= 0, ...
    'SMOKE:F1_COST', 'fun1 cost invalid');
assert(isfinite(r1.cost_prep_s) && isfinite(r1.cost_iter_s) && ...
    r1.cost_prep_s >= 0 && r1.cost_iter_s >= 0, 'SMOKE:F1_TIMING', ...
    'fun1 GMD-decomposition / iteration timings must be separately reported');
assert(strcmp(r1.state.engine, 'GAMP') && ...
    r1.state.phi_recon_rel_err <= 1e-10, 'SMOKE:F1_ENGINE', ...
    'fun1 must report engine=GAMP and a valid Phi~=G*F reconstruction');
assert(r1.iters >= 1 && r1.iters <= 30 && r1.iters == fix(r1.iters), ...
    'SMOKE:F1_ITERS', 'fun1 iters out of range');
assert(ischar(r1.stop_reason) && ischar(r1.algorithm_version), ...
    'SMOKE:F1_META', 'fun1 metadata fields invalid');

% ---------- fun2: 1 sweep (also exercises E4 asset load + phi fingerprint) ----------
cfg2 = struct('Tsweeps', 1);
r2 = fun2_bgmrf_uamp_v2(Y, A, sigma2, cfg2);
assert(isequal(size(r2.h_hat), [Q 1]), 'SMOKE:F2_DIM', ...
    'fun2 h_hat must be %d x 1', Q);
assert(all(isfinite(r2.h_hat(:))), 'SMOKE:F2_FINITE', ...
    'fun2 h_hat not finite');
assert(isfinite(r2.cost) && isreal(r2.cost) && r2.cost >= 0, ...
    'SMOKE:F2_COST', 'fun2 cost invalid');
assert(r2.iters >= 1 && r2.iters <= 30 && r2.iters == fix(r2.iters), ...
    'SMOKE:F2_ITERS', 'fun2 iters out of range');
assert(ischar(r2.stop_reason) && ischar(r2.algorithm_version), ...
    'SMOKE:F2_META', 'fun2 metadata fields invalid');
assert(isfield(r2, 'state') && isfield(r2.state, 'rho') && ...
    isequal(size(r2.state.rho), [Q 1]) && all(isfinite(r2.state.rho(:))), ...
    'SMOKE:F2_STATE', 'fun2 rho state invalid');

fprintf('=== R3_SMOKE_DETERMINISTIC_PASS fun1-gamp(engine=%s,recon=%.3g,iters=%d) fun2(iters=%d) Q=%d ===\n', ...
    r1.state.engine, r1.state.phi_recon_rel_err, r1.iters, r2.iters, Q);
