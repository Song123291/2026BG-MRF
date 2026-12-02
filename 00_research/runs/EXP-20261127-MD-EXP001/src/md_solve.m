function [x, info] = md_solve(A, rhs, want_cond)
%MD_SOLVE  Solve A x = rhs WITHOUT ever forming an explicit inverse.
%
% The P0 audit (section 3.6) requires: "C is only ever SOLVED, an explicit
% inverse is forbidden; cond(C) is recorded".  This helper tries a Cholesky
% factorisation first (fast and stable for a symmetric positive definite
% matrix, which the covariance C is by construction), and falls back to
% mldivide (LU with partial pivoting) when the Cholesky fails, which can
% happen when the covariance is numerically indefinite at a very large
% coupling.  The method actually used is RECORDED, never silently switched.
%
% ARGUMENTS
%   A        : square matrix
%   rhs      : right-hand side (vector or matrix)
%   want_cond: optional, default true.  When true the 2-norm condition
%              number is computed (an SVD; for the 16x16 and 18x18 systems of
%              this round that is negligible next to the moment evaluation).

if nargin < 3, want_cond = true; end
assert(isequal(size(A, 1), size(A, 2)), 'MD_SOLVE:SQUARE', 'A must be square');
assert(all(isfinite(A(:))), 'MD_SOLVE:NONFINITE', 'A has a non-finite entry');
info = struct();
info.method = '';
info.cond = NaN;
info.rcond = NaN;
info.regularization = 0;

[R, p] = chol(A);
if p == 0
    x = R \ (R' \ rhs);
    info.method = 'chol';
else
    info.method = 'mldivide';
    x = A \ rhs;
end

if want_cond
    info.cond = cond(A);
    info.rcond = rcond(A);
end
info.rel_resid = norm(A * x - rhs, 'fro') / max(norm(rhs, 'fro'), eps);
end
