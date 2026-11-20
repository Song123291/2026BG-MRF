function CASE = case_builder_v1(chan_seed, snrp_db, cfg)
% CASE_BUILDER_V1 — V599-FIVEFUN 统一数据契约：每个 (信道,SNRp) 只生成一次真实信道、
% A、Y、ybar 与噪声，打包成只读结构 CASE 交给五个 Fun。真值 h/h2 只用于生成 Y 与
% 离线 NMSE，不进入任何 Fun 的输入字段。
%
% 输入：chan_seed（信道 rng 种子；验证轮用已消费段样本）、snrp_db（每导频 SNRp，dB）
%       cfg（可选）.dev_mode(true=额外存 W 供确定性验证) .noise_base(默认 4250000000)
%            .c_index/.s_index（噪声种子偏移，默认 1/1） .N/.M/.kv/.ltau/.L
% 一致性：逐行复刻 V570/v598_formal.m 的注册配方（一致性轮已证信道逐位复现）。
if nargin < 3, cfg = struct(); end
if ~isfield(cfg, 'dev_mode'),   cfg.dev_mode = false; end
if ~isfield(cfg, 'noise_base'), cfg.noise_base = 4250000000; end
if ~isfield(cfg, 'N'),  cfg.N = 64;  end
if ~isfield(cfg, 'M'),  cfg.M = 128; end
if ~isfield(cfg, 'kv'), cfg.kv = 8;  end
if ~isfield(cfg, 'ltau'), cfg.ltau = 5; end
if ~isfield(cfg, 'L'),  cfg.L = 64;  end
if ~isfield(cfg, 'c_index'), cfg.c_index = 1; end
if ~isfield(cfg, 's_index'), cfg.s_index = 1; end

N = cfg.N; M = cfg.M; kv = cfg.kv; ltau = cfg.ltau;
Q = (2*kv+1)*(ltau+1); P = Q; L = cfg.L;

% ---- 候选格（formal L23） ----
[ck, cl_] = cand_grid_local(Q, ltau, kv);

% ---- 观测矩阵 Φ（formal L24–L38 逐行镜像：Xp 选择阵 ∘ A_mat 单位模相位） ----
obs_k0 = N/2 + ck; obs_l0 = M/2 + cl_;
A_mat = zeros(P, Q);
for jj = 1:P
    for ii = 1:Q
        if cl_(ii) <= obs_l0(jj)
            A_mat(jj, ii) = exp(1i*2*pi*(obs_l0(jj)-cl_(ii))*ck(ii)/(M*N));
        end
    end
end
xg = zeros(N, M); xg(N/2+1, M/2+1) = 1;
Xp = zeros(P, Q);
for jj = 1:P
    for ii = 1:Q
        Xp(jj, ii) = xg(mod(obs_k0(jj)-mod(ck(ii), N), N)+1, mod(obs_l0(jj)-cl_(ii), M)+1);
    end
end
A = Xp .* A_mat;   % = 单位模对角阵（102 奇异值全 1）

% ---- 真实信道（formal L48–L71 同配方；rng=信道种子） ----
eva_delay_ns = [0 30 150 310 370 710 1090 1730 2510];
eva_power_db = [0 -1 -2 -3 -5 -7 -5 -6 -9];
delay_idx = round(eva_delay_ns*1e-9*M*15e3);
power_lin = 10.^(eva_power_db/10);
rng(chan_seed, 'twister');
Hh = complex(zeros(N, M));
for ip = 1:numel(delay_idx)
    k0 = randi([-kv, kv]);
    for isub = 1:8
        dk = randi([-2, 2]); dl = randi([-2, 2]);
        gg = sqrt(power_lin(ip)/8/2)*(randn + 1i*randn);
        kx = mod(k0+dk, N); ll = max(delay_idx(ip)+dl, 0);
        Hh(kx+1, ll+1) = Hh(kx+1, ll+1) + gg;
    end
end
Hh = Hh/max(norm(Hh(:)), eps);
h = complex(zeros(Q, 1));
for q = 1:Q
    kq = floor((q-1)/(ltau+1)) - kv; ll = mod(q-1, ltau+1);
    h(q) = Hh(mod(kq, N)+1, ll+1);
end
h2 = norm(h)^2;

% ---- 观测与噪声（formal L80–L84 同配方；rng=噪声种子） ----
tau_w = 10^(-snrp_db/10);
tau_eff = tau_w/L;
Ah = A*h;
sd = cfg.noise_base + (cfg.c_index-1)*49 + (cfg.s_index-1)*7;
rng(sd, 'twister');
W = sqrt(tau_w/2)*(randn(P, L) + 1i*randn(P, L));
Y = Ah + W;
ybar = mean(Y, 2);

CASE = struct();
CASE.A = A; CASE.Y = Y; CASE.ybar = ybar;
CASE.sigma2 = tau_w; CASE.tau_eff = tau_eff; CASE.L = L;
CASE.meta = struct('chan_seed', chan_seed, 'snrp_db', snrp_db, ...
    'noise_seed', sd, 'N', N, 'M', M, 'Q', Q, 'P', P, 'kv', kv, 'ltau', ltau);
CASE.truth = struct('h', h, 'h2', h2);   % 仅离线评价；不得传给 Fun
if cfg.dev_mode
    CASE.W = W;                          % 仅 dev 验证模式保存
end
end
