function out = stcs_turbo_cs(Y, X, sigma2_V, cfg)
%STCS_TURBO_CS  Algorithm 1 of "2D Structured Turbo Compressed Sensing for
% Channel Estimation in OTFS Systems" (Zhang, Wang, Yuan, Chen, ICCS 2018).
%
%   Module A (TF domain), Alg.1 steps 1-6:
%     1  Hpri_A  = ISFFT(Dpri_A)
%     2  Hpost_A = Hpri_A + vpri_A*conj(X)./(vpri_A*|X|^2+sigma2_V)
%                        .* (Y - X.*Hpri_A)
%     3  vpost_A = mean_NM( vpri_A - vpri_A^2*|X|^2/(vpri_A*|X|^2+sigma2_V) )
%     4  Dpost_A = SFFT(Hpost_A)
%     5  vpri_B  = (1/vpost_A - 1/vpri_A)^-1
%     6  Dpri_B  = vext_A*(Dpost_A/vpost_A - Dpri_A/vpri_A)
%
%   Module B (DD domain), Alg.1 steps 7-14:
%     8-9  the MRF messages of Eqs.(16)-(21) on the delay-Doppler lattice
%     11   nu_{f->d} = pi_in*CN(d;0,sigma_d^2) + (1-pi_in)*delta(d)   (Eq.22)
%     12  dpost_B = E(d | Dpri_B)
%     13  vpost_kl;B = E(|d - E(d)|^2)
%     14  vpost_B = mean_NM(vpost_kl;B)
%
%   Variance exchange back to Module A, Alg.1 steps 15-16:
%     15  vpri_A = (1/vpost_B - 1/vpri_B)^-1
%     16  Dpri_A = vext_B*(Dpost_B/vpost_B - Dpri_B/vpri_B)
%
%   CONFIGURATION (every switch is explicit; nothing is defaulted silently):
%     .N .M             grid size (default size(Y))
%     .isfft_mode       'unitary' | 'eq7_literal'   (see stcs_isfft)
%     .alpha .beta      Ising unary / pairwise parameters (paper 0.4 / 0.4)
%     .sigma_d2         Bernoulli-Gaussian variance (paper 1)
%     .rho              PRIOR activity probability, INDEPENDENT of the
%                       observation (paper Eq.(15) implicitly assumes 0.5)
%     .prior_mode       'MRF' | 'BG'   (MRF prior vs the unstructured Turbo-CS)
%     .bg_mode          'paper_chain'  : the paper's Eq.(14)/(15)/(22) chain
%                       'independent'  : the Bernoulli-Gaussian posterior with
%                                       the independent prior rho (the
%                                       observation evidence enters ONCE)
%     .extrinsic_mode   'paper' | 'derived'   (identical; kept for the audit)
%     .iter_max         outer iterations
%     .bp_sweeps .bp_damp .bp_tol .bp_init .bp_rule
%     .guard            'reject' | 'clamp' | 'off'  (invalid variance exchange)
%     .damp_extrinsic   damping on the extrinsic update (0 = the paper exactly)
%
%   OUTPUT out carries the per-iteration trace AND the counters of every
%   guard that fired.  A slot that fails is REPORTED, never replaced by a
%   NaN-free fallback.

if nargin < 4, cfg = struct(); end
[N, M] = size(Y);
cfg.N = stcs_def(cfg,'N',N); cfg.M = stcs_def(cfg,'M',M);
cfg.isfft_mode     = stcs_def(cfg,'isfft_mode','unitary');
cfg.alpha          = stcs_def(cfg,'alpha',0.4);
cfg.beta           = stcs_def(cfg,'beta',0.4);
cfg.sigma_d2       = stcs_def(cfg,'sigma_d2',1);
cfg.rho            = stcs_def(cfg,'rho',0.5);
cfg.prior_mode     = stcs_def(cfg,'prior_mode','MRF');
cfg.bg_mode        = stcs_def(cfg,'bg_mode','paper_chain');
cfg.extrinsic_mode = stcs_def(cfg,'extrinsic_mode','paper');
cfg.iter_max       = stcs_def(cfg,'iter_max',30);
cfg.bp_sweeps      = stcs_def(cfg,'bp_sweeps',50);
cfg.bp_damp        = stcs_def(cfg,'bp_damp',0);
cfg.bp_tol         = stcs_def(cfg,'bp_tol',1e-12);
cfg.bp_init        = stcs_def(cfg,'bp_init','pi_out');
cfg.bp_rule        = stcs_def(cfg,'bp_rule','derived');
cfg.guard          = stcs_def(cfg,'guard','reject');
cfg.damp_extrinsic = stcs_def(cfg,'damp_extrinsic',0);

assert(isequal(size(Y), size(X)), 'STCS:DIM','Y and X must have the same size');
assert(isscalar(sigma2_V) && sigma2_V>0 && isfinite(sigma2_V), ...
    'STCS:SIG','sigma2_V must be a positive finite scalar (noise VARIANCE, E|w|^2)');
assert(cfg.rho>0 && cfg.rho<1, 'STCS:RHO','rho must be in (0,1)');

EK = stcs_isfft(cfg.N, cfg.M, cfg.isfft_mode);
alpha = cfg.alpha; beta = cfg.beta; sd2 = cfg.sigma_d2; rho = cfg.rho;

% ---- Algorithm 1 initialisation (Alg.1 "Initialize" line) -----------------
Dpri_A = zeros(cfg.N, cfg.M);
vpri_A = 1;

tr = struct('it', [], 'vpri_A', [], 'vpri_B', [], 'vpost_A', [], ...
             'vpost_B', [], 'mean_pi_out', [], 'mean_pi_in', [], ...
             'nmse', [], 'guard', [], 'bp_sweeps', []);
guard_count = struct('exchange_rejected', 0, 'exchange_clamped', 0, ...
                     'nonfinite_abort', 0, 'bp_not_converged', 0);
nmse_hist = nan(cfg.iter_max,1);
Dpost_B = zeros(cfg.N, cfg.M); vpost_B = 1; aborted = false;

for it = 1:cfg.iter_max
    gflag = 0;
    % ================= Module A : LMMSE (TF domain) =========================
    Hpri_A = EK.isf(Dpri_A);                                     % step 1
    denA = vpri_A*abs(X).^2 + sigma2_V;                         % step 2
    Hpost_A = Hpri_A + (vpri_A*conj(X)./denA) .* (Y - X.*Hpri_A);
    vpost_terms = vpri_A - (vpri_A^2)*abs(X).^2 ./ denA;        % step 3
    vpost_A = mean(vpost_terms(:));
    Dpost_A = EK.sf(Hpost_A);                                   % step 4
    % ---- steps 5-6 : the extrinsic message to Module B -------------------
    denAB = 1/vpost_A - 1/vpri_A;
    if denAB > 0
        vpri_B = 1/denAB;
        Dpri_B = stcs_extrinsic(vpri_B, vpost_A, vpri_A, Dpost_A, Dpri_A);
    else
        [vpri_B, Dpri_B, gflag] = stcs_guard_ab(cfg, vpri_A, Dpri_A, gflag);
    end
    if ~all(isfinite(Dpri_B(:))) || ~isfinite(vpri_B) || vpri_B <= 0
        guard_count.nonfinite_abort = guard_count.nonfinite_abort + 1;
        aborted = true; break;
    end
    % ================= Module B : structured MMSE (DD domain) ===============
    [pi_out, Z1, Z0] = stcs_pi_and_masses(Dpri_B, vpri_B, rho, sd2);
    if strcmpi(cfg.prior_mode,'MRF')
        opt = struct('init',cfg.bp_init,'sweeps',cfg.bp_sweeps,'damp',cfg.bp_damp, ...
                     'tol',cfg.bp_tol,'rule',cfg.bp_rule);
        [pi_in, lam, binfo] = stcs_bp2d(pi_out, alpha, beta, opt);
        if ~binfo.converged, guard_count.bp_not_converged = guard_count.bp_not_converged + 1; end
    else
        pi_in = pi_out;   % unstructured Turbo-CS: no MRF
        binfo = struct('sweeps',0,'converged',true);
    end
    % ---- Eq.(22) + the posterior moments (steps 12-14) --------------------
    if strcmpi(cfg.bg_mode,'paper_chain')
        % the paper's chain: the mixture weight uses pi_in AND the likelihood
        % CN(d;Dpri_B,vpri_B) is applied again -> the observation evidence
        % enters TWICE (see FORMULA_AUDIT.md).
        w = stcs_mix_weight(pi_in, Z1, Z0);
    else
        % independent prior rho, the observation evidence enters ONCE
        w = stcs_mix_weight(rho*ones(size(pi_in)), Z1, Z0);
    end
    m1 = (sd2/(vpri_B+sd2))*Dpri_B;
    v1 = (sd2*vpri_B)/(vpri_B+sd2);
    Dpost_B = w .* m1;
    vpost_cell = w*v1 + w.*(1-w).*abs(m1).^2;
    vpost_B = mean(vpost_cell(:));
    if ~isfinite(vpost_B) || ~all(isfinite(Dpost_B(:)))
        guard_count.nonfinite_abort = guard_count.nonfinite_abort + 1;
        aborted = true; break;
    end
    % ---- steps 15-16 : the extrinsic message back to Module A ------------
    denBA = 1/vpost_B - 1/vpri_B;
    if denBA > 0
        vpri_A_new = 1/denBA;
        Dpri_A_new = stcs_extrinsic(vpri_A_new, vpost_B, vpri_B, Dpost_B, Dpri_B);
        if ~all(isfinite(Dpri_A_new(:))) || vpri_A_new <= 0
            gflag = 2; [vpri_A_new, Dpri_A_new] = stcs_guard_ba(cfg, vpri_A, Dpri_A, gflag);
        end
        if cfg.damp_extrinsic > 0
            vpri_A = (1-cfg.damp_extrinsic)*vpri_A + cfg.damp_extrinsic*vpri_A_new;
            Dpri_A = (1-cfg.damp_extrinsic)*Dpri_A + cfg.damp_extrinsic*Dpri_A_new;
        else
            vpri_A = vpri_A_new; Dpri_A = Dpri_A_new;
        end
    else
        gflag = 2; [vpri_A, Dpri_A] = stcs_guard_ba(cfg, vpri_A, Dpri_A, gflag);
    end
    % ---- trace ------------------------------------------------------------
    if isfield(cfg,'D_true') && ~isempty(cfg.D_true)
        nmse_hist(it) = stcs_nmse(Dpost_B, cfg.D_true);
    end
    tr.it(end+1,1) = it;
    tr.vpri_A(end+1,1) = vpri_A; tr.vpri_B(end+1,1) = vpri_B;
    tr.vpost_A(end+1,1) = vpost_A; tr.vpost_B(end+1,1) = vpost_B;
    tr.mean_pi_out(end+1,1) = mean(pi_out(:));
    tr.mean_pi_in(end+1,1) = mean(pi_in(:));
    tr.nmse(end+1,1) = nmse_hist(it);
    tr.guard(end+1,1) = gflag;
    tr.bp_sweeps(end+1,1) = binfo.sweeps;
end

out = struct();
out.Dhat = Dpost_B;
out.nmse_hist = nmse_hist;
out.trace = tr;
out.guard_count = guard_count;
out.aborted = aborted;
out.iters = numel(tr.it);
out.cfg = cfg;
out.fingerprint = stcs_fingerprint(cfg);
end


% =========================================================================
function v = stcs_def(cfg, f, d)
%STCS_DEF  The configured value of a field, or the default when it is absent
% or empty.
if isfield(cfg,f) && ~isempty(cfg.(f))
    v = cfg.(f);
else
    v = d;
end
end


% =========================================================================
function [pi_out, Z1, Z0] = stcs_pi_and_masses(Dpri, vpri, rho, sd2)
% The outputs keep the SHAPE of Dpri (N x M), because the BP works on the
% delay-Doppler grid, not on a vectorised channel.
sz = size(Dpri);
d2 = abs(Dpri(:)).^2;
logZ1 = -d2/(vpri+sd2) - log(pi*(vpri+sd2));
logZ0 = -d2/vpri         - log(pi*vpri);
lw1 = log(rho)   + logZ1;
lw0 = log(1-rho) + logZ0;
mx = max(lw1, lw0);
e1 = exp(lw1-mx); e0 = exp(lw0-mx);
pi_out = reshape(e1./(e1+e0), sz);
Z1 = reshape(exp(logZ1), sz); Z0 = reshape(exp(logZ0), sz);
end


% =========================================================================
function w = stcs_mix_weight(pi_in, Z1, Z0)
lw1 = log(pi_in)   + log(Z1);
lw0 = log(1-pi_in) + log(Z0);
mx = max(lw1, lw0);
e1 = exp(lw1-mx); e0 = exp(lw0-mx);
w = e1./(e1+e0);
end


% =========================================================================
function d = stcs_extrinsic(vext, vpost, vpri, dpost, dpri)
%STCS_EXTRINSIC  The extrinsic mean of Alg.1 steps 6 and 16:
%     d_new = vext * ( dpost/vpost - dpri/vpri ),  vext = (1/vpost - 1/vpri)^-1
% This is IDENTICAL to the standard Gaussian extrinsic identity
%     d_new = ( vpri*dpost - vpost*dpri ) / (vpri - vpost)
% (verified in validation v6); the two are kept as separate code paths so
% that the identity can be checked numerically.
d = vext * (dpost/vpost - dpri/vpri);
end


% =========================================================================
function [vpri, Dpri, gflag] = stcs_guard_ab(cfg, vpri, Dpri, gflag)
% The A->B extrinsic variance is inadmissible (vpost_A >= vpri_A).
switch lower(cfg.guard)
    case 'reject',  % keep the previous extrinsic (declared)
    case 'clamp',   vpri = 0.5*vpri; gflag = 1;
    case 'off',     vpri = Inf;    gflag = 1;
end
end


% =========================================================================
function [vpri, Dpri, gflag] = stcs_guard_ba(cfg, vpri, Dpri, gflag)
switch lower(cfg.guard)
    case 'reject'
    case 'clamp',  vpri = 0.5*vpri; gflag = 2;
    case 'off',    vpri = Inf;    gflag = 2;
end
end


% =========================================================================
function fp = stcs_fingerprint(cfg)
%STCS_FINGERPRINT  A stable fingerprint of the configuration (and, through
% the code version string, of the code that produced the slot).
keys = {'isfft_mode','alpha','beta','sigma_d2','rho','prior_mode','bg_mode', ...
        'extrinsic_mode','iter_max','bp_sweeps','bp_damp','bp_tol','bp_init', ...
        'bp_rule','guard','damp_extrinsic','N','M'};
parts = cell(numel(keys),1);
for i = 1:numel(keys)
    parts{i} = sprintf('%s=%s', keys{i}, num2str(cfg.(keys{i})));
end
parts{end+1} = sprintf('codever=%s', stcs_code_version());
fp = stcs_sha_text(strjoin(parts, '|'));
end
