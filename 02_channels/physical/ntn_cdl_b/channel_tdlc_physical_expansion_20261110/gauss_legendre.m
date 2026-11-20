function [x,w] = gauss_legendre(n,a,b)
% GAUSS_LEGENDRE  N-POINT GAUSS-LEGENDRE NODES AND WEIGHTS ON [a,b].
%
% The nodes are the eigenvalues of the Jacobi matrix of the Legendre
% polynomials (Golub-Welsch).  That matrix has a ZERO diagonal and the
% off-diagonal entries k/sqrt(4k^2-1), k = 1..n-1: any other set of
% off-diagonal entries gives the nodes of a different orthogonal family and
% a systematically wrong quadrature.
if nargin < 3, a = -1; b = 1; end
if n == 1
    x = (a+b)/2;  w = b-a;
    return;
end
k = (1:n-1)';
beta = k./sqrt(4*k.^2-1);
J = diag(beta,1) + diag(beta,-1);
[V,D] = eig(J);
x = diag(D);
% THE FIRST COMPONENT OF EACH EIGENVECTOR: diag() of a 1-by-n row would be
% an n-by-n DIAGONAL MATRIX, so the row is squared element-wise.
w = 2*(V(1,:).^2);
x = (b-a)/2*x + (a+b)/2;
w = (b-a)/2*w(:);
end
