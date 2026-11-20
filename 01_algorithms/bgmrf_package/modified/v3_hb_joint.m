function out = v3_hb_joint(action, varargin)
% V3_HB_JOINT -- THE MODEL'S OWN COMPLETE-DATA OBJECTIVE OVER ALPHA, ITS
% GRADIENT, AND THE EXACT CONDITIONAL MAXIMISER.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / HB
%
% =====================================================================
% WHY THIS FILE EXISTS
% =====================================================================
% THE FROZEN HB ARM UPDATES
%     alpha_lk = 3*chi / ( mulm_lk/gamma_l + zeta_l )
% WHICH IS THE MODE OF THE **ALPHA BLOCK ALONE** (the block is
% Gamma(3chi+1, rate = mulm_lk/gamma_l + zeta_l), whose mode is
% (shape-1)/rate = 3chi/rate). BUT THE SAME MODEL PUTS **num = C*alpha**
% INTO THE h BLOCK AND THE ZETA BLOCK, SO ALPHA ALSO ENTERS
%     (a) THE log(num) TERM OF THE h BLOCK,
%     (b) THE DATA TERM -num*|h|^2/gamma OF THE h BLOCK,
%     (c) THE ALPHA BLOCK'S OWN RATE (through mulm) -- WHICH IS CONSTANT
%         IN ALPHA, SO IT IS NOT A PROBLEM,
%     (d) THE ZETA BLOCK'S TERM -zeta_l*sum_k alpha_lk, AND
%     (e) THE ZETA BLOCK'S **EVIDENCE** TERM (nK+1)*log(sum_k alpha_lk),
%         WHICH THE PREVIOUS ROUND DROPPED ENTIRELY.
% SO THE FROZEN UPDATE IS A **SURROGATE** UPDATE. THIS FILE MAKES THE
% OBJECTIVE EXPLICIT SO THAT THE DIFFERENCE CAN BE MEASURED: DOES THE
% FROZEN UPDATE INCREASE THE MODEL'S OWN OBJECTIVE?
%
% =====================================================================
% THE OBJECTIVE (THE ALPHA-DEPENDENT PART OF log p(h,alpha,gamma,zeta,lambda))
% =====================================================================
%   Q(alpha) = sum_lk log num_lk
%            - sum_lk num_lk*e_lk*ginv_l / 2
%            + shape_a*sum_lk log alpha_lk
%            - sum_lk alpha_lk*(mulm_lk*ginv_l + zeta_l)
%            + sum_l (nK+1)*log(sum_k alpha_lk)          [the zeta evidence]
%            - sum_l zeta_l*sum_k alpha_lk
% WHERE
%   e_lk     = THE POSTERIOR SECOND MOMENT E[|h_lk|^2] (WHAT THE
%              CONDITIONAL USES),
%   ginv_l   = THE EFFECTIVE 1/gamma_l. IN THE COMPLETE-DATA READING IT
%              IS THE POINT VALUE 1/gamma_l; IN THE MEAN-FIELD READING
%              IT IS E[1/gamma_l]. **E[1/gamma] MUST BE USED, NEVER
%              1/E[gamma]** (JENSEN: E[1/gamma] >= 1/E[gamma]).
%   shape_a  = 3*chi+1 FOR THE MODEL AS DECLARED. THE PREVIOUS ROUND
%              USED 3*chi, WHICH CHANGES THE MAXIMISER.
% (THE FACTOR 1/2 IN THE DATA TERM IS THE ONE OF THE COMPLEX NORMAL
% DENSITY: OMEGA_lk = gamma_l/num_lk IS THE PRIOR **VARIANCE**.)
% EVERY TERM IS CONCAVE IN ALPHA, SO THE MAXIMISER IS UNIQUE AND A CYCLIC
% COORDINATE ASCENT WITH EXACT 1-D MAXIMISATIONS CONVERGES TO IT.
%
% =====================================================================
% THE GRADIENT
% =====================================================================
%   dQ/dalpha_j = [C'(1./num)]_j - [C'(e.*ginv)]_j / 2 + shape_a/alpha_j
%                 - mulm_j.*ginv - 2*zeta_j
%                 + (nK+1)/sum_k alpha_lk          [the zeta evidence]
%
% =====================================================================
% THE COUPLING
% =====================================================================
% IN THE HB ARM THE NEIGHBOURHOOD IS ON THE **k AXIS** (THE DOPPLER GRID)
% AND THE SHIFT IS **ONE COLUMN**. THE ROWS ARE INDEPENDENT, SO THE
% CYCLIC COORDINATE ASCENT IS VECTORISED OVER THE ROWS.
switch action
    case 'objective'
        alpha = varargin{1}; e = varargin{2}; ginv = varargin{3};
        zeta = varargin{4}; chi = varargin{5}; beta = varargin{6};
        opt = varargin{7};
        [nL,nK] = size(alpha);
        ginv = reshape(ginv,nL,1); zeta = reshape(zeta,nL,1);
        num = v3_hb_model('num',alpha,beta);
        elk = reshape(e,nL,nK);
        mulm = v3_hb_model('mulm',elk,beta);
        Q = sum(sum(log(num))) - sum(sum(num.*elk.*ginv))/2 ...
            + opt.shape_a*sum(sum(log(alpha))) ...
            - sum(sum(alpha.*(mulm.*ginv + zeta))) ...
            - sum(zeta.*sum(alpha,2));
        if opt.zeta_evidence
            Q = Q + sum((nK+1)*log(sum(alpha,2)));
        end
        out = Q;
    case 'gradient'
        alpha = varargin{1}; e = varargin{2}; ginv = varargin{3};
        zeta = varargin{4}; chi = varargin{5}; beta = varargin{6};
        opt = varargin{7};
        [nL,nK] = size(alpha);
        ginv = reshape(ginv,nL,1); zeta = reshape(zeta,nL,1);
        num = v3_hb_model('num',alpha,beta);
        elk = reshape(e,nL,nK);
        mulm = v3_hb_model('mulm',elk,beta);
        c1 = v3_hb_model('cshift',1./num,beta);
        c2 = v3_hb_model('cshift',elk.*ginv,beta);
        g = c1 - c2/2 + opt.shape_a./alpha - mulm.*ginv - 2*zeta;
        if opt.zeta_evidence
            g = g + (nK+1)./repmat(sum(alpha,2),1,nK);
        end
        out = g;
    case 'map'
        % THE EXACT CONDITIONAL MAXIMISER BY CYCLIC COORDINATE ASCENT
        % (THE 1-D SUB-PROBLEMS ARE SOLVED BY A SAFEGUARDED NEWTON
        % ITERATION, VECTORISED OVER THE INDEPENDENT ROWS).
        alpha = varargin{1}; e = varargin{2}; ginv = varargin{3};
        zeta = varargin{4}; chi = varargin{5}; beta = varargin{6};
        maxsweeps = varargin{7}; tol = varargin{8}; opt = varargin{9};
        [nL,nK] = size(alpha);
        ginv = reshape(ginv,nL,1); zeta = reshape(zeta,nL,1);
        elk = reshape(e,nL,nK);
        mulm = v3_hb_model('mulm',elk,beta);
        % THE LINEAR COEFFICIENT w = C'*(e.*ginv) (THE DATA TERM)
        w = v3_hb_model('cshift',elk.*ginv,beta);
        a = alpha;                       % THE WORKING COPY
        Srow = sum(a,2);
        nsw = 0; maxrel = Inf;
        for sw=1:maxsweeps
            dmax = 0;
            for k=1:nK
                % ---- THE COEFFICIENTS OF THE 1-D SUB-PROBLEM ------------
                c1 = beta*(v3_hb_col(a,k-1) + v3_hb_col(a,k+1));
                haslo = (k-1 >= 1); hashi = (k+1 <= nK);
                c2 = zeros(nL,1); c3 = zeros(nL,1);
                if haslo
                    c2 = v3_hb_col(a,k-1) + beta*v3_hb_col(a,k-2);
                end
                if hashi
                    c3 = v3_hb_col(a,k+1) + beta*v3_hb_col(a,k+2);
                end
                wj = w(:,k)/2 + mulm(:,k).*ginv + 2*zeta;
                told = a(:,k);
                tnew = v3_hb_solve(told,c1,c2,c3,haslo,hashi,wj,beta, ...
                    opt.shape_a, opt.zeta_evidence, nK+1, Srow-told);
                a(:,k) = tnew;
                Srow = Srow - told + tnew;
                dt = tnew - told;
                dmax = max(dmax, max(abs(dt)./max(abs(tnew),realmin)));
            end
            nsw = sw; maxrel = dmax;
            if dmax <= tol, break; end
        end
        num = v3_hb_model('num',a,beta);
        g = v3_hb_joint('gradient',a,e,ginv,zeta,chi,beta,opt);
        out = struct('alpha',a,'num',num,'sweeps',nsw,'max_rel_step',maxrel, ...
                     'the_grad',g,'the_kkt',max(abs(g(:))));
    otherwise
        error('V3:HB_JOINT_API','the unknown v3_hb_joint action %s', action);
end
end
% =========================================================================
function x = v3_hb_col(a, k)
% THE COLUMN k OF a, OR A ZERO COLUMN IF k IS OUTSIDE THE GRID (THE ZERO
% FILL OF THE COUPLING OPERATOR).
[nL,~] = size(a);
if k < 1 || k > size(a,2), x = zeros(nL,1); else, x = a(:,k); end
end
% =========================================================================
function t = v3_hb_solve(t0,c1,c2,c3,haslo,hashi,wj,beta,shape_a,use_z,nev,Srest)
% THE EXACT 1-D MAXIMISER OF THE COORDINATE SUB-PROBLEM
%   f(t) = log(t+c1) + [lo]*log(beta*t+c2) + [hi]*log(beta*t+c3)
%          + [z]*nev*log(Srest+t) - wj*t + shape_a*log(t)
% WHICH IS STRICTLY CONCAVE (f'' < 0). A SAFEGUARDED NEWTON ITERATION
% WITH A BRACKETING FALLBACK IS USED, AND IT IS VECTORISED OVER THE ROWS.
t = t0(:);
lo = zeros(size(t)); hi = inf(size(t));
for it=1:80
    f1 = 1./(t+c1) + shape_a./t - wj;
    f2 = -1./(t+c1).^2 - shape_a./t.^2;
    if haslo
        den = beta*t + c2;
        f1 = f1 + beta./den;
        f2 = f2 - beta^2./den.^2;
    end
    if hashi
        den = beta*t + c3;
        f1 = f1 + beta./den;
        f2 = f2 - beta^2./den.^2;
    end
    if use_z
        f1 = f1 + nev./(Srest+t);
        f2 = f2 - nev./(Srest+t).^2;
    end
    % THE BRACKET: f1 > 0 MEANS THE MAXIMUM IS TO THE RIGHT OF t.
    % (THE BRACKET MUST BE UPDATED WITH A MASK: MULTIPLYING BY A LOGICAL
    % ZERO WOULD DESTROY THE OTHER END.)
    pos = (f1 > 0);
    ip = find(pos); iq = find(~pos);
    lo(ip) = max(lo(ip), t(ip));
    hi(iq) = min(hi(iq), t(iq));
    tn = t - f1./f2;
    bad = ~(isfinite(tn) & tn > 0 & tn > lo & tn < hi);
    if any(bad)
        mid = 0.5*(lo+hi);
        mid(~isfinite(mid)) = 2*t(~isfinite(mid));
        mid(mid <= 0) = 0.5*t(mid<=0);
        tn(bad) = mid(bad);
    end
    if max(abs(tn-t)) <= 1e-15*max(max(abs(tn)),1)
        t = tn; break
    end
    t = tn;
end
end
