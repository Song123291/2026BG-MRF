# 各向异性 BG+MRF 汇总子程序（2026-11-04）

入口：`algorithms/bgmrf/fun6_anisotropic_bgmrf_uamp_v1.m`。
UAMP、BG 后验、BP、Bethe 配分函数、参数更新均为同一文件的局部函数；不需要 experiments 路径、实验配置或数据文件。运行 setup_current_program 后可直接调用。
新增算法身份为 ANISOTROPIC_BGMRF_UAMP_GEM_PACKAGE_V1。原 fun2 及原算法数学实现保留。setup 仅增加新入口的路径解析检查；新增文件不代表旧冻结清单已重新验收，历史结果仍对应各自原始文件。

```matlab
run('<WORKTREE>/项目迁移/current_program_r2/setup_current_program.m');
cfg = struct('node_k',node_k,'node_l',node_l,'Tsweeps',30, ...
             'eta',0.4,'beta_nu',0.3,'beta_tau',0.3,'v_act',0.0236921);
out = fun6_anisotropic_bgmrf_uamp_v1(Y,A,sigma2,cfg);
h_hat = out.h_hat;
```

A 为 P×Q，Y 为 P×L。Y 的各列必须观测同一个 h，且列间噪声独立、方差均为 sigma2。内部 y=mean(Y,2)，tau_eff=sigma2/L；单列时直接使用 sigma2。sigma2 是复噪声方差，不是标准差或精度。
node_k/node_l 是 A 每一列对应的整数网格坐标；只连接坐标差为 1 的相邻节点，无周期边。多普勒方向 k 变化对应 beta_nu，时延方向 l 变化对应 beta_tau。也可用 cfg.K、cfg.Lg 指定完整矩形，列顺序必须为 q=(k-1)*Lg+l（时延变化最快）。坐标不要求连续矩形。

## 模型和迭代

s_i∈{-1,+1}，+1 表示激活；h_i|s_i=+1 ~ CN(0,v)，非激活为零。

log p(s) = -eta Σs_i + beta_nu Σ_(E_nu)s_i s_j + beta_tau Σ_(E_tau)s_i s_j - logZ。
每条无向边只计一次；BP 的先验 log-odds 为 -2 eta。

每轮顺序：UAMP 线性消息 → BG 对数证据 → BP 支撑推断 → 条件后验矩 → 固定本轮统计更新参数 → 下一轮使用更新值。消息状态连续保留。

| 参数或状态 | 更新 |
|---|---|
| UAMP | vp=vh*lambda；p=A_u*h-vp.*g；g=(R-p)./(vp+tau_eff)；vq=1/mean(lambda./(vp+tau_eff))；q=h+vq*A_u'*g |
| BG 证据 | ell=log(vq/(vq+v))+abs(q).^2*(1/vq-1/(vq+v)) |
| 支撑概率 | BP 使用 ell-2*eta 和按方向分配的逐边耦合，得到 rho=P(s=+1) 与边矩 |
| 条件矩 | mu=v*q/(vq+v)，u=v*vq/(vq+v)，h=rho.*mu，V=rho.*(u+abs(mu).^2)-abs(h).^2；外层阻尼作用于 V |
| v | sum(rho.*(abs(mu).^2+u))/sum(rho)，经 em_damping 阻尼及 v_box 裁剪；激活质量过小时保持 |
| eta、beta_nu、beta_tau | 固定本轮 S_post、Tnu_post、Ttau_post，最大化 Q=-eta*S_post+beta_nu*Tnu_post+beta_tau*Ttau_post-logZ_Bethe(theta) |
| 噪声方差 | 使用输入 sigma2，保持已知固定 |

支持参数 M 步重新计算每个候选先验的 BP 和 logZ；对完整 Q 做考虑实际步长的差分，投影梯度确定可行方向，归一化方向后回溯。只接受 Qtrial>=Qold-1e-10*max(1,abs(Qold))。先验 BP 不收敛、边节点不一致、非有限目标或回溯失败时保持参数并记录原因；后验 BP 不收敛时跳过支持参数更新。
树图下 Bethe 配分函数精确；有环图上为近似 GEM。固定统计 Q 的接受条件不保证观测证据、NMSE 或各参数在每轮单调改善。与离线精确 stripe 校准算法具有不同身份。

## 默认值及控制选项

| cfg 字段 | 默认值 / 含义 |
|---|---|
| Tsweeps | 30，固定外层轮数 |
| eta / eta_box | 0.4 / [-3,3] |
| beta_nu、beta_tau / beta_box | 0.3、0.3 / [0,0.6] |
| v_act / v_box | 0.0236921 / [1e-6,1] |
| damp | 0.1，后验方差中的旧值权重 |
| em_damping | 1，方差 EM 新值权重 |
| em_mass_floor | 1e-3 |
| bp_damping | 0.1，BP 旧消息权重 |
| bp_maxit / bp_tol | 30 / 1e-6，后验 BP |
| prior_bp_maxit / prior_bp_tol | 120 / 1e-9，先验 BP |
| fd_step / direction_step_max | 1e-3 / 0.05 |
| backtrack_max | 5，每次步长减半 |
| mode | full：学习 eta、双方向 beta、v；fixed：四者全固定；eta_only：学习 eta 和 v，两个耦合均固定为 cfg.beta_nu；bg_activity：两个耦合为零，eta 用解析更新，同时更新 v |

输出 `eta_used,beta_nu_used,beta_tau_used,v_used` 是产生最终估计的参数；`*_after` 是最后 M 步后的参数，固定预算结束后可能尚未用于推断。`traj_*` 保留逐轮使用值、更新值、Q、梯度、接受原因和 BP 诊断；`theta_final` 为最后更新后的 [eta;beta_nu;beta_tau]，不会冒充产生最终估计的参数。

## 来源和修正

来源及 SHA256 见 ANISOTROPIC_MRF_SOURCE_ORIGIN.json。主要来源为 2026-11-04 full-adaptive 实验和 2026-10-29 UAMP/EM 原语；汇总时移除实验配置依赖，并修正：

1. 上界处最大化问题的投影梯度应为 min(g,0)，保留向内负方向。
2. 有限差分只裁剪被求导坐标，不能用该坐标的 box 裁剪整个参数向量。
3. 独立 BG 在 rho_bar=0/1 时的 eta 边界方向。
4. fixed 模式同时固定 v。

验证：tests/test_anisotropic_bgmrf_package.m；实际 MATLAB 日志见 ANISOTROPIC_MRF_TEST.log。覆盖三节点树的穷举后验、完整 Q 梯度（含负 eta 与零 beta）、方差 EM、上界向内更新、固定模式、坐标乱序建图、重复观测方差和独立 BG 解析更新。没有运行全场景性能实验。
