function md_dbg_stripe2()
% A scratch probe that replicates the stripe recursion step by step.
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
K = G.K; L = G.L; nS = 2 ^ L; nSt = K - 1;
h = -2.1972245773362196 * ones(G.Q, 1);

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
b_nu = 0; b_tau = 0;
M = zeros(nS, nS, nSt);
for k = 1:nSt
    M(:, :, k) = exp(b_nu * (ws * ws.'));
end
fprintf('M(:,:,1) unique: %s\n', mat2str(unique(M(:, :, 1))'));

Dr = Ds(1, :);
mx = max(Dr);
tf = sum(Dr .* exp(-mx));
f = (Dr .* exp(-mx)) / tf;
fs = zeros(K, nS);
fs(1, :) = f;
for k = 1:nSt
    g = (permute(M(:, :, k), [2 1]) * reshape(f, nS, 1)) .* reshape(Ds(k + 1, :), nS, 1);
    tg = sum(g);
    f = reshape(g / tg, 1, nS);
    fs(k + 1, :) = f;
end
fprintf('fs(1,:) first 6: %s\n', mat2str(fs(1, 1:6), 8));
fprintf('fs(2,:) first 6: %s\n', mat2str(fs(2, 1:6), 8));

b = ones(1, nS);
bs = zeros(K, nS);
bs(K, :) = b;
for k = nSt:-1:1
    b = reshape(sum(M(:, :, k) .* (Ds(k + 1, :) .* b), 2), 1, nS);
    bs(k, :) = b;
end
fprintf('bs(4,:) first 4: %s  (min %.6g max %.6g)\n', mat2str(bs(4, 1:4), 8), min(bs(4,:)), max(bs(4,:)));
fprintf('bs(3,:) first 4: %s  (min %.6g max %.6g)\n', mat2str(bs(3, 1:4), 8), min(bs(3,:)), max(bs(3,:)));
fprintf('bs(2,:) first 4: %s  (min %.6g max %.6g)\n', mat2str(bs(2, 1:4), 8), min(bs(2,:)), max(bs(2,:)));
fprintf('bs(1,:) first 4: %s  (min %.6g max %.6g)\n', mat2str(bs(1, 1:4), 8), min(bs(1,:)), max(bs(1,:)));

for k = 1:nSt
    g = reshape(fs(k, :), nS, 1) .* (M(:, :, k) .* ...
        (reshape(Ds(k + 1, :), nS, 1) .* reshape(bs(k + 1, :), nS, 1)));
    pm = reshape(sum(g, 2), 1, nS);
    pm = pm / sum(pm);
    fprintf('Pm(%d,:) first 6: %s\n', k, mat2str(pm(1:6), 8));
    fprintf('   fs(%d,:) first 6: %s\n', k, mat2str(fs(k, 1:6), 8));
    fprintf('   bs(%d,:) first 6: %s\n', k, mat2str(bs(k, 1:6), 8));
end
end
