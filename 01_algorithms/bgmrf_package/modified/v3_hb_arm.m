function out = v3_hb_arm(Y, A, sigma2, cfg)
% V3_HB_ARM -- THE HB ARM UNDER THE CLOSED PROJECT MODEL, WITH THE
% VARIANTS EXPLICITLY LABELLED.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / HB
%
% =====================================================================
% THE VARIANTS (EACH ONE HAS ITS OWN IDENTITY STRING AND ITS OWN RESULT
% FILE; NONE OF THEM IS CALLED "THE SAME ALGORITHM" AS ANOTHER)
% =====================================================================
%   cfg.variant = 'frozen_plug'   IDENTITY 'HB_V3_FROZEN_PLUG'
%       THE SEMANTICS OF THE FROZEN CODE fun4_hbprior_uamp_v2.m:
%         gamma_l   = sqrt(max(S_l,1e-10)/lambda)  (THE MODE OF THE p=1 GIG)
%         Omega_lk  = gamma_l/num_lk               (THE PRIOR VARIANCE)
%         alpha_lk  = 3*chi/(mulm_lk/gamma_l + zeta_l)  (THE SURROGATE MAP)
%         zeta_l    = (nK+1)/sum_k alpha_lk
%         lambda    = (nL+1)/sum_l gamma_l
%       **THE EXPRESSIONS OF THIS PATH ARE THE FROZEN SOURCE'S OWN
%       EXPRESSIONS, VERBATIM, SO THAT THE OUTPUT IS BIT-FOR-BIT THE
%       FROZEN OUTPUT** (CHECKED BY v3_probe_hb_frozen).
%   cfg.variant = 'gig_moment'   IDENTITY 'HB_V3_GIG_MOMENT'
%       THE GIG MOMENTS OF THE MODEL'S OWN CONDITIONAL
%       (p = 1-nK, a = 2*lambda, b = 2*S_l) INSTEAD OF THE POINT VALUES:
%         gamma_l   = E[gamma_l]
%         Omega_lk  = 1/(num_lk*E[1/gamma_l])   (THE PRECISION IS
%                     num_lk*E[1/gamma_l]; **E[1/gamma], NEVER
%                     1/E[gamma]**)
%         alpha_lk  = 3*chi/(mulm_lk*E[1/gamma_l] + zeta_l)  (STILL THE
%                     SURROGATE MAP: THE MODEL'S OWN CONDITIONAL
%                     MAXIMISER IS NOT USED HERE)
%         lambda    = (nL+1)/sum_l E[gamma_l]
%       **A MODEL CHANGE** (A DIFFERENT JOINT DENSITY IS IMPLIED): IT IS
%       REGISTERED AS SUCH AND IT IS NEVER CALLED THE FROZEN ALGORITHM.
%   cfg.variant = 'closed_joint'  IDENTITY 'HB_V3_CLOSED_JOINT'
%       THE GIG MOMENTS **AND** THE EXACT CONDITIONAL MAXIMISER OF THE
%       MODEL'S OWN COMPLETE-DATA OBJECTIVE (v3_hb_joint 'map' WITH THE
%       ZETA-BLOCK EVIDENCE TERM AND THE SHAPE 3*chi+1).
%   cfg.variant = 'gig_moment_wronginv' IDENTITY 'HB_V3_GIG_MOMENT_WRONG_INV'
%       **THE NEGATIVE CONTROL.** THE SAME AS gig_moment, BUT THE PRIOR
%       PRECISION IS num_lk/E[gamma_l] AND THE ALPHA RATE IS
%       mulm_lk/E[gamma_l] + zeta_l: THE POINT VALUE 1/E[gamma] IS USED
%       WHERE THE MODEL REQUIRES E[1/gamma]. IT IS A DELIBERATE DEFECT
%       AND IT IS NOT A CANDIDATE.
%   cfg.variant = 'closed_joint_gp'   IDENTITY 'HB_V3_CLOSED_JOINT_GP'
%       closed_joint **PLUS THE REGISTERED MODEL CHANGE**: THE HYPERPRIOR
%       OF gamma IS Gamma(nK+1, lambda) INSTEAD OF Exp(lambda). THE JOINT
%       DENSITY'S GAMMA BLOCK THEN CONTRIBUTES +nK*log(gamma_l), WHICH
%       **EXACTLY CANCELS** THE h BLOCK'S -nK*log(gamma_l); THE
%       VARIATIONAL OBJECTIVE'S GAMMA-PART IS THEREFORE BOUNDED ABOVE AND
%       THE CONDITIONAL BECOMES THE **p = 1** GIG. **IT CHANGES THE
%       MODEL** (A DIFFERENT JOINT DENSITY), SO IT IS NEVER CALLED THE
%       FROZEN ALGORITHM AND IT IS NEVER INHERITED FROM ANY ROUND.
%   cfg.variant = 'closed_joint_gp_z' IDENTITY 'HB_V3_CLOSED_JOINT_GP_Z'
%       closed_joint_gp **PLUS THE JOINT CONDITIONAL OF zeta**:
%       zeta_l = nK/(2 sum_k alpha_lk) INSTEAD OF (nK+1)/sum_k alpha_lk.
%       THE ALPHA-ONLY OBJECTIVE v3_hb_joint('objective') ALREADY CARRIES
%       THE -2*zeta TERM (THE ZETA BLOCK **AND** THE ALPHA BLOCK'S RATE),
%       SO THE MARGINAL VALUE IS INCONSISTENT WITH THE OBJECTIVE THAT THE
%       ALPHA MAP MAXIMISES. **IT CHANGES THE FIXED POINT.**
%
% =====================================================================
% THE UPDATE ORDER (Gauss-Seidel; THE VALUE USED IS STATED)
% =====================================================================
%   0 the UAMP message, from the PREVIOUS round's h_hat, vh and g
%   1 num = C*alpha                    (the PREVIOUS alpha)
%   2 Omega                            (the PREVIOUS gamma / E[1/gamma])
%   3 h_hat, var                       (the NEW message, the OLD Omega)
%   4 S_l = sum_k num*E[|h|^2]         (the OLD num, the NEW h)
%   5 gamma                            (the OLD lambda, the NEW S_l)
%   6 mulm                             (the NEW h)
%   7 alpha                            (the NEW gamma statistic, the NEW
%                                       mulm, the OLD zeta)
%   8 zeta                             (the NEW alpha)
%   9 lambda                           (the NEW gamma statistic)
%  10 vh = mean(var)
%
% =====================================================================
% THE OUTPUT SEMANTICS ARE MEASURED, NOT ALIGNED AWAY
% =====================================================================
% h_hat IS COMPUTED AT STEP 3 (WITH THE PRE-UPDATE STATE) WHILE alpha,
% zeta AND lambda ARE RETURNED AFTER STEPS 7-9. THE GAP BETWEEN THE
% RETURNED h AND THE h RECOMPUTED FROM THE RETURNED STATE IS RECORDED
% (TWICE: WITH THE LAST MESSAGE, AND WITH A FRESH MESSAGE).
%
% THE INPUT CONTRACT: only {Y, A, sigma2} plus the configuration. THE
% TRUTH AND THE NMSE ARE NEVER INPUTS; THE NMSE IS COMPUTED BY THE
% CALLER FOR EVALUATION ONLY.
if nargin < 4 || isempty(cfg), cfg = struct(); end
if ~isfield(cfg,'Tmax'),      cfg.Tmax = 1000; end
if ~isfield(cfg,'nL'),        cfg.nL = 40; end
if ~isfield(cfg,'beta_hb'),   cfg.beta_hb = 0.5; end
if ~isfield(cfg,'chi'),       cfg.chi = 0.5; end
if ~isfield(cfg,'init'),      cfg.init = 0.25; end
if ~isfield(cfg,'variant'),   cfg.variant = 'frozen_plug'; end
if ~isfield(cfg,'save_at'),   cfg.save_at = [30 100 300 1000]; end
if ~isfield(cfg,'mstep_sweeps'), cfg.mstep_sweeps = 60; end
if ~isfield(cfg,'mstep_tol'),    cfg.mstep_tol = 1e-12; end
if ~isfield(cfg,'diverge_limit'), cfg.diverge_limit = 1e150; end
% THE TWO REGISTERED OPTIONS (BOTH DEFAULT TO THE PREVIOUS BEHAVIOUR, SO
% THE ALREADY REPORTED VARIANTS ARE BIT-FOR-BIT UNCHANGED).
%   cfg.hyper     'exp' (DEFAULT) | 'gamma_nK1'
%       'exp'        THE DECLARED MODEL: p(gamma_l | lambda) = Exp(lambda).
%       'gamma_nK1'  **A MODEL CHANGE**: p(gamma_l | lambda) =
%                    Gamma(nK+1, lambda). THE JOINT DENSITY'S GAMMA BLOCK
%                    THEN CONTRIBUTES +nK*log(gamma_l), WHICH **EXACTLY
%                    CANCELS** THE h BLOCK'S -nK*log(gamma_l) (ONE -log
%                    GAMMA PER (l,k), nK OF THEM). THE VARIATIONAL
%                    OBJECTIVE'S GAMMA-PART IS THEREFORE **BOUNDED ABOVE**
%                    (THE LOG GAMMA TERMS VANISH) AND THE CONDITIONAL
%                    BECOMES THE **p = 1** GIG. WITH THE DECLARED Exp
%                    HYPERPRIOR THE OBJECTIVE IS **UNBOUNDED ABOVE** ALONG
%                    gamma -> 0 (SEE v3_probe_hb_collapse), SO NO
%                    ITERATION CAN CONVERGE: THE TRAJECTORY RUNS AWAY.
%   cfg.zeta_mode 'marginal_mean' (DEFAULT) | 'joint_map'
%       'marginal_mean'  THE PREVIOUS ROUND'S VALUE, (nK+1)/sum_k alpha.
%       'joint_map'      **THE MODEL'S OWN JOINT CONDITIONAL MAXIMISER**:
%                        THE JOINT DENSITY HAS -zeta_l*sum_k alpha_lk (THE
%                        ZETA BLOCK) **AND** -sum_lk alpha_lk*zeta_l (THE
%                        ALPHA BLOCK'S RATE), SO
%                        d/dzeta_l [ nK log zeta_l - 2 zeta_l sum_k alpha_lk ]
%                        = 0 GIVES zeta_l = nK/(2 sum_k alpha_lk). THE
%                        ALPHA-ONLY OBJECTIVE v3_hb_joint('objective') ALREADY
%                        CARRIES THE -2*zeta TERM, SO THE MARGINAL VALUE IS
%                        **INCONSISTENT WITH THE OBJECTIVE THE ALPHA MAP
%                        MAXIMISES**.
if ~isfield(cfg,'hyper'),     cfg.hyper = 'exp'; end
if ~isfield(cfg,'zeta_mode'), cfg.zeta_mode = 'marginal_mean'; end
% THE VARIANT NAME **ENCODES THE CONFIGURATION**: A BASE NAME PLUS THE
% OPTIONAL FLAGS. ONE NAME, ONE ALGORITHM, AND THE IDENTITY STRING IS
% DERIVED FROM THE SAME NAME. (THE FIRST VERSION OF THIS FILE LET A
% FLAG DECIDE WHILE THE NAME ONLY LABELLED IT, AND TWO NEW VARIANTS
% CAME OUT **IDENTICAL** -- CAUGHT BY THE SMOKE PROBE.)
%   THE BASE NAMES
%     frozen_plug          THE SEMANTICS OF THE FROZEN CODE
%     gig_moment           THE GIG MOMENTS OF THE MODEL'S CONDITIONAL
%     closed_joint         THE MODEL'S OWN CONDITIONAL MAXIMISERS
%     gig_moment_wronginv  **THE NEGATIVE CONTROL**
%   THE FLAGS (IN THE NAME, IN THIS ORDER)
%     _gp  THE HYPERPRIOR OF gamma IS Gamma(nK+1, lambda) INSTEAD OF
%          Exp(lambda) -- **A MODEL CHANGE**: THE JOINT DENSITY'S GAMMA
%          BLOCK THEN CONTRIBUTES +nK*log(gamma_l), WHICH EXACTLY CANCELS
%          THE h BLOCK'S -nK*log(gamma_l), SO THE VARIATIONAL OBJECTIVE
%          IS BOUNDED ABOVE (WITH THE Exp HYPERPRIOR IT IS **UNBOUNDED
%          ABOVE**, SEE v3_probe_hb_collapse) AND THE CONDITIONAL BECOMES
%          THE **p = 1** GIG.
%     _z   zeta USES THE MODEL'S OWN JOINT CONDITIONAL MAXIMISER
%          nK/(2 sum_k alpha_lk) INSTEAD OF (nK+1)/sum_k alpha_lk. THE
%          ALPHA-ONLY OBJECTIVE ALREADY CARRIES THE -2*zeta TERM, SO THE
%          MARGINAL VALUE IS INCONSISTENT WITH THE OBJECTIVE THE ALPHA MAP
%          MAXIMISES.
%     _h3  THE h BLOCK'S PRIOR PRECISION IS **3** num_lk E[1/gamma_l]
%          INSTEAD OF num_lk E[1/gamma_l]. THE JOINT DENSITY'S ALPHA
%          BLOCK CONTRIBUTES -sum_lk alpha_lk mulm_lk E[1/gamma_l], AND THE
%          IDENTITY sum_k alpha_lk mulm_lk = sum_k num_lk |h_lk|^2 MAKES
%          THAT AN **EXTRA** num_lk/gamma_l ON THE h PRECISION. THE ARM
%          (AND THE FROZEN CODE) DROP THAT TERM.
%     _bc  THE GAMMA CONDITIONAL'S b IS THE **COMPLETE-DATA** ONE
%          (S_l + 2 T_l) INSTEAD OF THE MEAN-FIELD ONE (S_l).
%     _fl  **THE PRIOR-PRECISION FLOOR** (MCMC-SBL'S gamma_min, WRITTEN
%          IN THE PRECISION FORM): THE EFFECTIVE PRECISION IS
%          min(num_lk*E[1/gamma_l], num_lk/init), I.E. THE PRIOR VARIANCE
%          IS NEVER BELOW **ITS OWN INITIAL VALUE** init/num_lk. IT IS A
%          **MODEL CHANGE** (IT CONSTRAINS THE VARIATIONAL FAMILY) AND IT
%          IS THE STANDARD REMEDY FOR THE **RUN-AWAY OF THE PRIOR
%          PRECISION** (E[1/gamma] -> 0 WOULD LEAVE THE ALPHA BLOCK WITH
%          NO DATA TERM, AND THE MODEL'S ALPHA BLOCK HAS NO FINITE
%          MAXIMISER IN THAT REGIME).
%     _pv  **THE PRIOR-VARIANCE CAP** (THE OPPOSITE DIRECTION): THE PRIOR
%          VARIANCE IS NEVER ALLOWED TO EXCEED ITS OWN INITIAL VALUE
%          init/num_lk, I.E. **THE PRIOR MAY NOT BE SWITCHED OFF**. IT
%          IS THE **MODEL CHANGE** THAT DIRECTLY TARGETS THE RUN-AWAY
%          DRIVER (E[1/gamma] -> 0): A BOUNDED PRIOR PRECISION KEEPS THE
%          ALPHA BLOCK'S DATA TERM ALIVE, SO ITS TARGET HAS AN INTERIOR
%          MAXIMISER. IT IS A **MODEL CHANGE** (IT CONSTRAINS THE
%          VARIATIONAL FAMILY) AND IT IS **NOT** THE SAME AS `_fl`
%          (`_fl` CAPS THE PRECISION, `_pv` CAPS THE VARIANCE).
BASES = {'frozen_plug','gig_moment','closed_joint','gig_moment_wronginv'};
[~,ordb] = sort(cellfun(@numel,BASES),'descend');
base = '';
for ib = ordb
    if strncmp(cfg.variant, BASES{ib}, numel(BASES{ib})), base = BASES{ib}; break; end
end
assert(~isempty(base), 'V3:HB_VARIANT', ...
    'the variant must start with one of %s', strjoin(BASES,', '));
rest = regexprep(cfg.variant(numel(base)+1:end), '^_+|_+$', '');
tok = {};
if ~isempty(rest), tok = strsplit(rest,'_'); end
cfg.hyper = 'exp'; cfg.zeta_mode = 'marginal_mean';
h3_flag = false; bc_flag = false; fl_flag = false; pv_flag = false;
for it=1:numel(tok)
    switch tok{it}
        case 'gp',  cfg.hyper = 'gamma_nK1';
        case 'z',   cfg.zeta_mode = 'joint_map';
        case 'h3',  h3_flag = true;
        case 'bc',  bc_flag = true;
        case 'fl',  fl_flag = true;
        case 'pv',  pv_flag = true;
        otherwise
            error('V3:HB_VARIANT', 'the unknown variant flag %s', tok{it});
    end
end
IDENT = ['HB_V3_' upper(base)];
for it=1:numel(tok), IDENT = [IDENT '_' upper(tok{it})]; end %#ok<AGROW>
% THE FOUR **ALREADY REGISTERED** IDENTITIES ARE KEPT **VERBATIM**: THEY
% ARE CITED IN THE REPORTS AND IN THE CORRECTION TABLE, SO THE NAME
% PARSING MUST NOT CHANGE THEM (THE FIRST REFACTOR TURNED
% 'HB_V3_GIG_MOMENT_WRONG_INV' INTO 'HB_V3_GIG_MOMENT_WRONGINV').
IDENT_FIXED = struct('frozen_plug','HB_V3_FROZEN_PLUG', ...
                     'gig_moment','HB_V3_GIG_MOMENT', ...
                     'closed_joint','HB_V3_CLOSED_JOINT', ...
                     'gig_moment_wronginv','HB_V3_GIG_MOMENT_WRONG_INV');
if isempty(tok) && isfield(IDENT_FIXED, base)
    IDENT = IDENT_FIXED.(base);
end
assert(any(strcmp(cfg.hyper,{'exp','gamma_nK1'})), 'V3:HB_HYPER', ...
    'the hyperprior of gamma must be exp or gamma_nK1');
assert(any(strcmp(cfg.zeta_mode,{'marginal_mean','joint_map'})), 'V3:HB_ZETAMODE', ...
    'the zeta update must be marginal_mean or joint_map');
assert(isscalar(cfg.Tmax) && cfg.Tmax==fix(cfg.Tmax) && cfg.Tmax>=1, ...
    'V3:HB_BUDGET','Tmax must be a positive integer');

P = size(Y,1); Q = size(A,2);
assert(size(A,1)==P, 'V3:HB_DIM','the rows of A must equal the rows of Y');
assert(isscalar(sigma2) && sigma2>0 && isfinite(sigma2), 'V3:HB_S2', ...
    'sigma2 must be a positive finite scalar');
nL = cfg.nL; nK = Q/nL;
assert(abs(nK-round(nK))<1e-12, 'V3:HB_NL_DIV','nL must divide Q');
beta_hb = cfg.beta_hb; chi = cfg.chi;
assert(isscalar(chi) && isfinite(chi) && chi>0, 'V3:HB_CHI','chi must be positive');
assert(isscalar(beta_hb) && isfinite(beta_hb) && beta_hb>=0, 'V3:HB_BETA', ...
    'beta_hb must be a finite nonnegative scalar');
assert(isscalar(cfg.init) && cfg.init>0 && isfinite(cfg.init), 'V3:HB_INIT', ...
    'init must be a positive finite scalar');

use_gig  = any(strcmp(base,{'gig_moment','closed_joint','gig_moment_wronginv'}));
wrong_inv = strcmp(base,'gig_moment_wronginv');
exact_a = strcmp(base,'closed_joint');
% THE REGISTERED MODEL CHANGE (THE HYPERPRIOR OF gamma) AND THE
% REGISTERED MODEL-CONSISTENCY FIXES (THE JOINT CONDITIONAL OF zeta, THE
% h BLOCK'S ALPHA-TERM, THE COMPLETE-DATA b).
gp_hyper = strcmp(cfg.hyper,'gamma_nK1');
zeta_joint = strcmp(cfg.zeta_mode,'joint_map');
identity = IDENT;
% THE OBJECTIVE OPTIONS: THE MODEL'S OWN (THE ZETA-BLOCK EVIDENCE TERM AND
% THE SHAPE 3*chi+1) FOR EVERY VARIANT, SO THAT THE ASCENT TEST IS ALWAYS
% PERFORMED ON **THE MODEL'S OWN** OBJECTIVE.
OPTQ = struct('shape_a',3*chi+1,'zeta_evidence',true);
% AND THE PREVIOUS ROUND'S OBJECTIVE (3*chi, NO ZETA EVIDENCE), FOR THE
% COMPARISON.
OPTV2 = struct('shape_a',3*chi,'zeta_evidence',false);

ybar = mean(Y,2);
tau_eff = sigma2/size(Y,2);
[U,S,~] = svd(A);
R = U'*ybar; Al = U'*A; lambda_uamp = real(diag(S*S'));

gamma = cfg.init*ones(nL,1);
alpha = cfg.init*ones(nL,nK);
zeta = ones(nL,1); lambda_hb = 1;
ginv_prior = 1./gamma;         % THE VALUE THE PRIOR PRECISION USES
h_hat = zeros(Q,1); vh = 1; g = zeros(P,1);

T = cfg.Tmax;
relh = nan(T,1); relgam = nan(T,1); relalp = nan(T,1);
dQ = nan(T,1); dQdir = nan(T,1); dQv2 = nan(T,1); Qo = nan(T,1); Qn = nan(T,1);
kkt = nan(T,1); kkt_rel = nan(T,1); misfit = nan(T,1);
gam_mean = nan(T,1); alp_mean = nan(T,1); zet_mean = nan(T,1); lam = nan(T,1);
S_max = nan(T,1); gig_rel = nan(T,1); nsw = nan(T,1); einv_rel = nan(T,1);
jensen_rel = nan(T,1);
h_norm = nan(T,1); alpha_gap = nan(T,1); ginv_mean = nan(T,1);
S_mean = nan(T,1); Elog_mean = nan(T,1); ginv_gain = nan(T,1);
bc_identity_rel_max = 0;
stop_reason = 'fixed-budget-end'; nonfinite = 0; tdone = 0;
save_at = unique(cfg.save_at(:)'); save_at = save_at(save_at>=1 & save_at<=T);
S_out = {}; save_idx = [];

t0 = tic;
for t=1:T
    oU = uamp_likelihood_paper_local(R, Al, lambda_uamp, h_hat, vh, tau_eff, ...
        struct('mode','faithful','g_init',g));
    g = oU.g; q_hat = oU.q_hat; vq = oU.vq;
    % ---- 1: num (the PREVIOUS alpha) --------------------------------------
    num = alpha + beta_hb * [zeros(nL,1), alpha(:,1:end-1)] + ...
          beta_hb * [alpha(:,2:end), zeros(nL,1)];
    % ---- 2: Omega (the PREVIOUS gamma, or the PREVIOUS E[1/gamma]) --------
    if ~use_gig
        Om = reshape(gamma(:)./num, Q, 1);       % the prior VARIANCE
    else
        % THE PRECISION IS num*ginv_prior; THE VARIANCE IS ITS INVERSE.
        pre = num.*reshape(ginv_prior,[],1);
        if h3_flag
            % **THE ALPHA BLOCK'S DEPENDENCE ON h.** THE JOINT DENSITY'S
            % ALPHA BLOCK CONTRIBUTES -sum_lk alpha_lk mulm_lk E[1/gamma_l]
            % TO THE h-PART OF THE VARIATIONAL OBJECTIVE, AND THE IDENTITY
            % sum_k alpha_lk mulm_lk = sum_k num_lk |h_lk|^2 MAKES THAT AN
            % **EXTRA** num_lk/gamma_l ON THE h PRECISION: THE PRIOR
            % PRECISION IS THEREFORE 3*num*E[1/gamma], NOT num*E[1/gamma].
            pre = 3*pre;
        end
        if fl_flag
            % **THE PRIOR-PRECISION FLOOR**: THE PRIOR VARIANCE IS NEVER
            % BELOW ITS OWN INITIAL VALUE init/num_lk, I.E. THE EFFECTIVE
            % PRECISION IS min(num_lk*E[1/gamma_l], num_lk/init).
            pre = min(pre, num/cfg.init);
        end
        Om = reshape(1./max(pre,realmin), Q, 1);
        if pv_flag
            % **THE PRIOR-VARIANCE CAP**: THE PRIOR VARIANCE IS NEVER
            % ALLOWED TO EXCEED ITS OWN INITIAL VALUE init/num_lk, I.E.
            % THE PRIOR MAY NOT BE SWITCHED OFF. IT DIRECTLY TARGETS THE
            % RUN-AWAY DRIVER (E[1/gamma] -> 0): A BOUNDED PRECISION
            % KEEPS THE ALPHA BLOCK'S DATA TERM ALIVE.
            Om = min(Om, reshape(cfg.init./num, Q, 1));
        end
    end
    % ---- 3: the h posterior ------------------------------------------------
    s_i = Om;
    var_i = s_i .* vq ./ (s_i + vq);
    mu_i = (s_i ./ (s_i + vq)) .* q_hat;
    h_hat = mu_i;
    h2lk = reshape(abs(mu_i).^2 + var_i, nL, nK);
    e = abs(mu_i).^2 + var_i;
    % ---- 4: S_l (the OLD num, the NEW h) -----------------------------------
    S_l = sum(num.*h2lk, 2);
    % ---- 5: gamma ----------------------------------------------------------
    % THE DECLARED GIG OF THE MODEL'S OWN CONDITIONAL:
    %   p = 1-nK, a = 2*lambda (THE OLD lambda), b = S_l (THE NEW S_l).
    % (THE MEAN-FIELD READING: THE ALPHA BLOCK'S RATE IS EVALUATED AT
    % E[1/gamma], WHICH IS CONSTANT IN gamma, SO THE T TERM DOES NOT
    % ENTER. b = S_l BECAUSE THE COMPLEX NORMAL DENSITY CARRIES THE
    % FACTOR 1/2: THE H BLOCK CONTRIBUTES -S_l/(2 gamma).)
    % **THE REGISTERED MODEL CHANGE**: WITH THE HYPERPRIOR
    % Gamma(nK+1, lambda) THE JOINT DENSITY'S GAMMA BLOCK CONTRIBUTES
    % +nK*log(gamma_l), WHICH CANCELS THE h BLOCK'S -nK*log(gamma_l)
    % EXACTLY, SO THE CONDITIONAL BECOMES THE **p = 1** GIG.
    if gp_hyper
        pG = 1;
    else
        pG = 1-nK;
    end
    aG = 2*lambda_hb; bG = S_l;
    if bc_flag
        % **THE COMPLETE-DATA b.** THE JOINT DENSITY'S GAMMA CONDITIONAL
        % IS GIG(p = 1-nK, a = 2*lambda, b = S_l + 2*T_l) WITH
        % T_l = sum_k alpha_lk mulm_lk, AND THE IDENTITY
        % sum_k alpha_lk mulm_lk = sum_k num_lk |h_lk|^2 GIVES T_l = S_l,
        % SO b = 3*S_l. (THE IDENTITY IS CHECKED, NOT ASSUMED.)
        h_left_p = [zeros(nL,1), h2lk(:,1:end-1)];
        h_right_p = [h2lk(:,2:end), zeros(nL,1)];
        mulm_pre = h2lk + beta_hb * (h_left_p + h_right_p);
        T_l = sum(alpha.*mulm_pre, 2);
        bG = S_l + 2*T_l;
        bc_identity_rel = max(abs(T_l-S_l)./max(abs(S_l),realmin));
        bc_identity_rel_max = max(bc_identity_rel_max, bc_identity_rel);
    end
    zG = sqrt(aG*bG);
    K0 = besselk(pG, zG, 1); K1 = besselk(pG+1, zG, 1); Km = besselk(pG-1, zG, 1);
    % THE GIG DEGENERATES WHEN S_l UNDERFLOWS (b = S_l -> 0): THE CLOSED
    % FORM IS THEN NOT REPRESENTABLE (E[1/gamma] -> INFINITY). THAT IS THE
    % MODEL'S OWN DEGENERATE ATTRACTOR (THE PRIOR PRECISION num*E[1/gamma]
    % -> INFINITY AND THE ESTIMATE COLLAPSES), SO THE TRAJECTORY IS
    % STOPPED **WITH A RECORDED REASON** INSTEAD OF CRASHING.
    if use_gig && ~(all(bG > 0) && all(isfinite(K0)) && all(K0 > 0))
        nonfinite = 3; stop_reason = 'the-gig-degenerated-at-iteration'; tdone = t-1; break
    end
    gam_gig = (K1./K0).*sqrt(bG./aG);        % E[gamma_l]
    Eim1_gig = (Km./K0).*sqrt(aG./bG);       % E[1/gamma_l]
    gam_mode_model = v3_hb_model('gig_mode',pG,aG,bG);
    if ~use_gig
        % THE FROZEN EXPRESSION, VERBATIM (fun4_hbprior_uamp_v2.m:64-65).
        a_num = sum(num .* h2lk, 2);
        gam_new = sqrt(max(a_num, 1e-10) / lambda_hb);
        Eim1_new = 1./gam_new;
        ginv_new = 1./gam_new;
    else
        gam_new = gam_gig;
        Eim1_new = Eim1_gig;
        if wrong_inv
            ginv_new = 1./gam_new;      % = 1/E[gamma] (THE DELIBERATE ERROR)
        else
            ginv_new = Eim1_gig;        % = E[1/gamma] (THE CORRECT ONE)
        end
    end
    % ---- 6: mulm (the NEW h) -----------------------------------------------
    h_left = [zeros(nL,1), h2lk(:,1:end-1)];
    h_right = [h2lk(:,2:end), zeros(nL,1)];
    mu_lm = h2lk + beta_hb * (h_left + h_right);
    % ---- 7: alpha ----------------------------------------------------------
    if exact_a
        % THE EXACT CONDITIONAL MAXIMISER OF THE MODEL'S OWN OBJECTIVE.
        mj = v3_hb_joint('map', alpha, e, Eim1_new, zeta, chi, beta_hb, ...
            cfg.mstep_sweeps, cfg.mstep_tol, OPTQ);
        alpha_new = mj.alpha;
        nsw(t) = mj.sweeps;
    else
        % THE SURROGATE MAP OF THE ALPHA BLOCK (THE FROZEN SEMANTICS).
        % THE RATE IS mulm_lk*ginv_l + zeta_l, WITH ginv_l THE VALUE THAT
        % THE VARIANT PUTS INTO THE PRIOR PRECISION:
        %   frozen_plug            ginv = 1/gamma_point
        %   gig_moment             ginv = E[1/gamma]
        %   gig_moment_wronginv    ginv = 1/E[gamma]  (THE NEGATIVE CONTROL)
        alpha_new = (3*chi) ./ (reshape(ginv_new, nL, 1) .* mu_lm + zeta);
    end
    % ---- 8: zeta ----------------------------------------------------------
    if zeta_joint
        % THE MODEL'S OWN JOINT CONDITIONAL MAXIMISER OF zeta:
        %   d/dzeta_l [ nK log zeta_l - zeta_l sum_k alpha_lk (the zeta
        %   block) - zeta_l sum_k alpha_lk (the alpha block's rate) ] = 0
        %   => zeta_l = nK / (2 sum_k alpha_lk).
        zeta_new = (nK/2) ./ sum(alpha_new, 2);
    else
        zeta_new = (nK+1) ./ sum(alpha_new, 2);
    end
    % ---- 9: lambda --------------------------------------------------------
    if gp_hyper
        % nL INDEPENDENT Gamma(nK+1, lambda): THE POSTERIOR OF lambda IS
        % Gamma(nL*(nK+1), sum_l gamma_l) => ITS MEAN IS
        % nL*(nK+1)/sum_l gamma_l.
        lambda_new = (nL*(nK+1)) / sum(gam_new);
    else
        lambda_new = (nL+1) / sum(gam_new);
    end
    % ---- THE MODEL'S OWN OBJECTIVE: THE ASCENT TEST -----------------------
    % THE COMPARISON IS MADE WITH A **FIXED** ginv AND A **FIXED** zeta (THE
    % ONES OF THIS STEP), SO THAT THE TWO Q VALUES DIFFER ONLY THROUGH
    % ALPHA. THE ginv IS THE MODEL'S OWN E[1/gamma] (THE MEAN-FIELD
    % READING), COMPUTED FROM THE DECLARED GIG, FOR EVERY VARIANT.
    ginv_model = Eim1_gig;
    Qo(t) = v3_hb_joint('objective', alpha, e, ginv_model, zeta, chi, beta_hb, OPTQ);
    Qn(t) = v3_hb_joint('objective', alpha_new, e, ginv_model, zeta, chi, beta_hb, OPTQ);
    dQ(t) = Qn(t) - Qo(t);
    gr = v3_hb_joint('gradient', alpha, e, ginv_model, zeta, chi, beta_hb, OPTQ);
    dQdir(t) = sum(gr(:).*(alpha_new(:)-alpha(:)));
    gnew = v3_hb_joint('gradient', alpha_new, e, ginv_model, zeta, chi, beta_hb, OPTQ);
    kkt(t) = max(abs(gnew(:)));
    kkt_rel(t) = kkt(t)/max(norm(gnew(:))/sqrt(numel(gnew)),realmin);
    % THE SAME COMPARISON ON THE PREVIOUS ROUND'S OBJECTIVE (3*chi, NO THE
    % ZETA EVIDENCE): IT IS RECORDED TO SEPARATE THE TWO DROPPED TERMS.
    Qo2 = v3_hb_joint('objective', alpha, e, ginv_model, zeta, chi, beta_hb, OPTV2);
    Qn2 = v3_hb_joint('objective', alpha_new, e, ginv_model, zeta, chi, beta_hb, OPTV2);
    dQv2(t) = Qn2 - Qo2;
    % ---- THE DIAGNOSTICS ---------------------------------------------------
    if t>1
        relh(t) = norm(h_hat-h_prev)/max(norm(h_prev),eps);
        relgam(t) = norm(gam_new-gamma)/max(norm(gamma),eps);
        relalp(t) = norm(alpha_new(:)-alpha(:))/max(norm(alpha(:)),eps);
    end
    gam_mean(t)=mean(gam_new); alp_mean(t)=mean(alpha_new(:));
    zet_mean(t)=mean(zeta_new); lam(t)=lambda_new;
    S_max(t)=max(S_l); S_mean(t)=mean(S_l); h_norm(t)=norm(h_hat);
    % E[log gamma_l] BY A CENTRAL DIFFERENCE IN THE MOMENT ORDER r:
    % log E[x^r] = (r/2)*log(b/a) + log K_{p+r}(z) - log K_p(z), AND
    % d/dr log E[x^r] AT r = 0 IS E[log x]. IT IS THE TERM THAT MAKES THE
    % DECLARED MODEL'S VARIATIONAL OBJECTIVE UNBOUNDED ABOVE.
    Elog_mean(t) = NaN;
    if use_gig && all(isfinite(K0)) && all(K0 > 0) && all(bG > 0)
        dr = 1e-3;
        Krp = besselk(pG+dr, zG, 1); Krm = besselk(pG-dr, zG, 1);
        if all(isfinite(Krp)) && all(isfinite(Krm)) && all(Krp>0) && all(Krm>0)
            Elog_mean(t) = mean(0.5*log(bG./aG) + (log(Krp)-log(Krm))/(2*dr));
        end
    end
    alpha_gap(t) = norm(alpha_new(:)-alpha(:))/max(norm(alpha(:)),eps);
    ginv_mean(t)=mean(ginv_model);
    % THE EMPIRICAL GAIN OF THE COLLAPSED DIRECTION: THE RATIO OF THE
    % MEAN E[1/gamma] FROM ONE ROUND TO THE NEXT. FOR THE DECLARED
    % MODEL IT IS **CONSTANT** (A LINEAR MAP, SEE v3_probe_hb_collapse).
    if t > 1 && isfinite(ginv_mean(t-1)) && ginv_mean(t-1) > 0
        ginv_gain(t) = ginv_mean(t)/ginv_mean(t-1);
    end
    gig_rel(t) = max(abs(gam_new-gam_mode_model)./max(abs(gam_mode_model),realmin));
    % THE JENSEN GAP: E[1/gamma] VERSUS 1/E[gamma] (A MODEL-LEVEL QUANTITY,
    % THE SAME FOR EVERY VARIANT) AND THE ERROR OF THE VARIANT'S OWN
    % PRIOR PRECISION AGAINST THE MODEL'S REQUIREMENT E[1/gamma].
    jensen_rel(t) = max(abs(Eim1_gig - 1./max(gam_gig,realmin))./max(abs(Eim1_gig),realmin));
    einv_rel(t) = max(abs(Eim1_gig - ginv_new)./max(abs(Eim1_gig),realmin));
    misfit(t) = norm(ybar - A*h_hat)^2/max(norm(ybar)^2,eps);
    % ---- THE CHECKPOINT ---------------------------------------------------
    if any(save_at==t)
        save_idx(end+1)=find(save_at==t,1);
        S_out{end+1}=struct('the_iter',t,'h_hat',h_hat,'gamma',gam_new, ...
            'alpha',alpha_new,'zeta',zeta_new,'lambda',lambda_new, ...
            'mu',mu_i,'var',var_i,'e',e,'Q',Qn(t),'dQ',dQ(t), ...
            'kkt',kkt(t),'kkt_rel',kkt_rel(t),'misfit',misfit(t), ...
            'ginv_model',ginv_model,'ginv_used',ginv_new, ...
            'gam_mode_model',gam_mode_model,'gam_gig',gam_gig, ...
            'Om',Om,'num',num,'S_l',S_l,'mstep_sweeps',nsw(t));
    end
    % ---- THE STATE ADVANCES -------------------------------------------------
    gamma = gam_new; Eim1 = Eim1_new; ginv_prior = ginv_new;
    alpha = alpha_new; zeta = zeta_new; lambda_hb = lambda_new;
    h_prev = h_hat; vh = mean(var_i);
    tdone = t;
    % ---- THE DIVERGENCE GUARD ----------------------------------------------
    if ~(all(isfinite(h_hat)) && all(isfinite(alpha(:))) && all(isfinite(gamma)) && ...
         all(alpha(:)>0) && all(gamma>0) && isfinite(vh))
        nonfinite = 1; stop_reason = 'nonfinite-at-iteration'; break
    end
    if max(abs(gam_new)) > cfg.diverge_limit || max(abs(alpha_new(:))) > cfg.diverge_limit
        nonfinite = 2; stop_reason = 'diverged-at-iteration'; break
    end
end
cost = toc(t0);

% ---- THE FINAL h RECOMPUTATIONS (FROM THE RETURNED STATE) -----------------
% (a) WITH THE LAST MESSAGE (q_hat, vq AS THEY ARE AT THE END).
num_f = alpha + beta_hb * [zeros(nL,1), alpha(:,1:end-1)] + ...
        beta_hb * [alpha(:,2:end), zeros(nL,1)];
if ~use_gig
    Om_f = reshape(gamma(:)./num_f, Q, 1);
elseif wrong_inv
    Om_f = reshape(1./max(num_f.*reshape(1./gamma,[],1),realmin), Q, 1);
else
    pre_f = num_f.*reshape(ginv_prior,[],1);
    if h3_flag, pre_f = 3*pre_f; end
    if fl_flag, pre_f = min(pre_f, num_f/cfg.init); end
    Om_f = reshape(1./max(pre_f,realmin), Q, 1);
    if pv_flag
        Om_f = min(Om_f, reshape(cfg.init./num_f, Q, 1));
    end
end
h_recomputed = (Om_f ./ (Om_f + vq)) .* q_hat;
rel_recompute = norm(h_recomputed-h_hat)/max(norm(h_hat),eps);
% (b) WITH A FRESH MESSAGE (THE UAMP MESSAGE IS RECOMPUTED FROM THE
%     RETURNED h_hat, vh AND g, AND THEN THE POSTERIOR IS RECOMPUTED).
oU2 = uamp_likelihood_paper_local(R, Al, lambda_uamp, h_hat, vh, tau_eff, ...
    struct('mode','faithful','g_init',g));
h_full = (Om_f ./ (Om_f + oU2.vq)) .* oU2.q_hat;
rel_recompute_full = norm(h_full-h_hat)/max(norm(h_hat),eps);

out = struct();
out.h_hat = h_hat; out.gamma = gamma; out.alpha = alpha; out.zeta = zeta;
out.lambda = lambda_hb; out.iters = tdone; out.cost = cost;
out.stop_reason = stop_reason; out.nonfinite = nonfinite;
out.variant = cfg.variant; out.identity = identity;
out.h_recomputed = h_recomputed; out.rel_recompute = rel_recompute;
out.h_recomputed_full = h_full; out.rel_recompute_full = rel_recompute_full;
out.config_used = cfg;
out.traj = struct('relh',relh,'relgam',relgam,'relalp',relalp, ...
    'dQ',dQ,'dQdir',dQdir,'dQv2',dQv2,'Qo',Qo,'Qn',Qn,'kkt',kkt,'kkt_rel',kkt_rel, ...
    'misfit',misfit,'gam_mean',gam_mean,'alp_mean',alp_mean, ...
    'zet_mean',zet_mean,'lam',lam,'S_max',S_max,'gig_rel',gig_rel, ...
    'einv_rel',einv_rel,'jensen_rel',jensen_rel,'nsw',nsw,'h_norm',h_norm, ...
    'alpha_gap',alpha_gap,'ginv_mean',ginv_mean,'S_mean',S_mean, ...
    'Elog_mean',Elog_mean,'ginv_gain',ginv_gain);
out.saved = S_out; out.saved_at = save_at(save_idx);
out.numerical_valid = all(isfinite(h_hat)) && all(isfinite(alpha(:))) && all(alpha(:)>0);
out.tau_eff = tau_eff; out.nL = nL; out.nK = nK;
out.the_gig_p = pG; out.the_hyper = cfg.hyper; out.the_zeta_mode = cfg.zeta_mode;
out.the_h3 = h3_flag; out.the_bc = bc_flag; out.the_fl = fl_flag; out.the_pv = pv_flag;
out.the_bc_identity_rel_max = bc_identity_rel_max;
out.the_objective_options = OPTQ; out.the_previous_objective_options = OPTV2;
end
