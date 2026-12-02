function md_bench()
% A scratch benchmark of the moment-evaluation hot path (development only).
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
S = md_states(G);
Th = S.Theta01;
h = -2.2 * ones(G.Q, 1);
theta = [h; 0.8; 1.2];
n = 30;

lp = Th * theta;
E = exp(lp);
P = E / sum(E);
X = Th .* P;

t0 = tic; for i = 1:n, lp = Th * theta; end, t_gemv = toc(t0) / n;
t0 = tic; for i = 1:n, Ee = exp(lp); end, t_exp = toc(t0) / n;
t0 = tic; for i = 1:n, Xb = Th .* P; end, t_bcast = toc(t0) / n;
t0 = tic; for i = 1:n, Xx = bsxfun(@times, Th, P); end, t_bsx = toc(t0) / n;
t0 = tic; for i = 1:n, Cb = Th' * Xb; end, t_gemm = toc(t0) / n;

% manual per-column row scaling into a preallocated buffer
Xl = zeros(size(Th));
t0 = tic;
for i = 1:n
    for c = 1:18
        Xl(:, c) = Th(:, c) .* P;
    end
end
t_loop = toc(t0) / n;
t0 = tic; for i = 1:n, Cl = Th' * Xl; end, t_gemm_l = toc(t0) / n;

% single precision variant
t0 = tic;
for i = 1:n
    Xs = single(Th) .* single(P);
    Cs = single(Th)' * Xs;
end
t_single = toc(t0) / n;

% the 16x16 spin block only
T = Th(:, 1:16);
t0 = tic; for i = 1:n, Xt = T .* P; Ct = T' * Xt; end, t_tt = toc(t0) / n;

% entropy
t0 = tic; for i = 1:n, pp = P(P > 0); H = -sum(pp .* log(pp)); end, t_ent = toc(t0) / n;

fprintf('gemv Th*theta      : %8.2f ms\n', t_gemv * 1000);
fprintf('exp                : %8.2f ms\n', t_exp * 1000);
fprintf('bcast Th.*P        : %8.2f ms\n', t_bcast * 1000);
fprintf('bsxfun Th.*P       : %8.2f ms\n', t_bsx * 1000);
fprintf('gemm Th''*X        : %8.2f ms\n', t_gemm * 1000);
fprintf('loop Th.*P         : %8.2f ms\n', t_loop * 1000);
fprintf('gemm Th''*Xloop    : %8.2f ms\n', t_gemm_l * 1000);
fprintf('LOOP TOTAL         : %8.2f ms\n', (t_loop + t_gemm_l) * 1000);
fprintf('single cov total   : %8.2f ms\n', t_single * 1000);
fprintf('16x16 block (T)    : %8.2f ms\n', t_tt * 1000);
fprintf('entropy            : %8.2f ms\n', t_ent * 1000);
Cbsub = Cb(1:16, 1:16);
fprintf('max abs diff bcast vs loop : %.3e\n', max(abs(Cb(:) - Cl(:))));
fprintf('max abs diff bcast vs 16   : %.3e\n', max(abs(Cbsub(:) - Ct(:))));
end
