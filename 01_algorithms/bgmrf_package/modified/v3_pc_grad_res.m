function res = v3_pc_grad_res(alpha, eta, e, a, b, beta, nD, Qc)
% V3_PC_GRAD_RES -- THE KKT RESIDUAL OF THE PC M STEP, FROM THE FISHER
% IDENTITY (AN INDEPENDENT DERIVATION FROM THE M STEP'S OWN 1-D
% SUB-PROBLEM).
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / PC
%
% THE MEASURE. THE FIRST-ORDER CONDITION OF THE M STEP IS
%   dQ_c/dalpha_j = [ C' * (1./eta - e) ]_j + a/alpha_j - b = 0.
% THIS IS THE **FISHER IDENTITY**: THE CHAIN RULE THROUGH eta = C*alpha
% GIVES C'(1./eta - e), AND THE HYPERPRIOR ADDS a/alpha_j - b. THE
% DERIVATION IS NOT THE 1-D SUB-PROBLEM DERIVATIVE THAT THE M STEP USES
% INTERNALLY, SO THE TWO ARE A CROSS-CHECK OF EACH OTHER.
%
% THE RESIDUALS RETURNED (THREE, ALL DIMENSIONLESS):
%   res(1) THE LOG-SCALE RESIDUAL max_j |alpha_j*g_j| / (1 + max_j |alpha_j*g_j|)
%          IN [0,1). IT IS THE RELATIVE MOVE A NEWTON STEP WOULD STILL
%          MAKE, AND IT DOES NOT DEPEND ON THE SCALE OF Q_c.
%   res(2) THE RAW DIMENSIONLESS RESIDUAL max_j |alpha_j*g_j|.
%   res(3) THE RELATIVE OBJECTIVE CHANGE max_j |alpha_j*g_j| / max(1,|Qc|),
%          i.e. HOW MUCH OF THE OBJECTIVE A SINGLE RELATIVE STEP OF SIZE
%          ONE STILL MOVES.
%
% THE ACCEPTANCE THRESHOLD IS C.tol.grad_res (PRE-REGISTERED).
alpha = alpha(:); e = e(:);
Q = numel(alpha);
assert(numel(eta)==Q, 'V3:GRES_DIM','eta and alpha must have the same length');
% ---- the Fisher gradient (the banded operator, never a dense C) ---------
r1 = 1./eta - e;
g = r1;
g(nD+1:end) = g(nD+1:end) + beta*r1(1:end-nD);
g(1:end-nD) = g(1:end-nD) + beta*r1(nD+1:end);
g = g + a./alpha - b;
% ---- the three residuals --------------------------------------------------
ags = alpha.*g;
m = max(abs(ags));
res = [m/(1+m), m, m/max(1,abs(Qc))];
end
