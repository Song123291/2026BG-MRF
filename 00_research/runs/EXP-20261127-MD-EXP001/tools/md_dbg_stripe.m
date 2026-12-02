function md_dbg_stripe()
% A scratch probe for the stripe marginal (development only).
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
K = G.K; L = G.L; nS = 2 ^ L;
h = -2.1972245773362196 * ones(G.Q, 1);   % logit(0.1)

ws = zeros(nS, L);
idx = (0:(nS - 1)).';
for l = 1:L
    ws(:, l) = bitget(idx, l);
end
u = zeros(K, L);
for q = 1:(K * L)
    k0 = floor((q - 1) / L); l0 = mod(q - 1, L);
    u(k0 + 1, l0 + 1) = h(q);
end
Edel = ws(:, 1:(L - 1)) .* ws(:, 2:L);
Ds = exp(u * ws.' + 0 * sum(Edel, 2).');
fprintf('size(Ds) = %s\n', mat2str(size(Ds)));
fprintf('Ds(1,:) = %s\n', mat2str(Ds(1, :), 8));

% the exact stripe-1 marginal (independent spins, one spin per column)
p1 = exp(h(1) * ws(:, 1)) .* ones(nS, 1);
for l = 2:L
    p1 = p1 .* (exp(h(l) * ws(:, l)) + 1);
end
p1 = p1 / sum(p1);
fprintf('independent P(w1=1) = %.10f   (must be 0.1)\n', sum(p1(ws(:,1)==1)));

% what the stripe routine gives
R = md_stripe(G, h, 0, 0);
fprintf('stripe marg (first 8) = %s\n', mat2str(R.marg(1:8)', 10));
fprintf('stripe mean marg = %.10f\n', mean(R.marg));
fprintf('Pm(1,:) first 8 = %s\n', mat2str(R.stripe_marg(1, 1:8), 10));
fprintf('p1 first 8       = %s\n', mat2str(p1(1:8)', 10));
fprintf('max|Pm1 - p1| = %.3e\n', max(abs(R.stripe_marg(1, :) - p1')));
end
