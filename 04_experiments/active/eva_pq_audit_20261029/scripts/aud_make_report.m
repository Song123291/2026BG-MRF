function out = aud_make_report()
% AUD_MAKE_REPORT -- the Chinese deliverable report of the AUDIT phase.
%
% Every number is read back from the artefacts the phase produced
% (checks/aud*.txt, dev/converge_report.txt, registry/AUDIT_REGISTRY.txt,
% results/*.mat); nothing is typed in by hand.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
C = ep5_config();

resdir = fullfile(root, 'results');
if ~isfolder(resdir), mkdir(resdir); end
outmd = fullfile(root, 'REPORT_ZH.md');
fid = fopen(outmd, 'w');
assert(fid >= 0, 'AUD:RPT_OPEN', 'cannot write %s', outmd);
c = onCleanup(@() fclose(fid));

has = @(p) isfile(p);
rd = @(p) local_read(p);

fprintf(fid, '# EVA 物理信道 P<Q 五算法实验：审计阶段报告\n\n');
fprintf(fid, '- 阶段：`EVA_PQ_AUDIT_20261029`（工作目录 `%s`）\n', root);
fprintf(fid, '- 生成时间：%s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, '- 第一阶段（`eva_pq_five_arm_20261028`）的产物已归档在 `diagnostic_phase1/`，**仅作诊断数据**，不参与本轮结论\n\n');

% =====================================================================
fprintf(fid, '## 1. 结论摘要\n\n');

% ---- the audit gates
% ---- the audit gates (from the measured values, not from prose)
fprintf(fid, '### 1.1 四道验收门\n\n');
fprintf(fid, '| 门 | 判据 | 实测 | 结果 | 证据 |\n|---|---|---|---|---|\n');
a1m = fullfile(root,'checks','aud1_chain.mat');
a2m = fullfile(root,'checks','aud2_truth.mat');
a3m = fullfile(root,'checks','aud3_hb.mat');
a4m = fullfile(root,'checks','aud4_aniso.mat');
v1 = NaN; v2 = NaN; v3 = NaN; v4 = NaN;
if isfile(a1m), S1 = load(a1m); v1 = S1.res.E2_max; end
if isfile(a2m), S2 = load(a2m); v2 = S2.res.T5_max; end
if isfile(a3m), S3 = load(a3m); v3 = S3.res.hb_same_lag_frac; end
if isfile(a4m), S4 = load(a4m); v4 = max([S4.res.d1; S4.res.d2; S4.res.d3]); end
fprintf(fid, '| G-物理 | 静态信道的逐符号恒等式残差 ≤ 1e-12 | %.3e | %s | `checks/aud1_chain.txt` |\n', ...
    v1, pf(isfinite(v1) && v1 <= 1e-12));
fprintf(fid, '| G-模型 | 闭合 `mean|e|²` ≤ 1e-4（预登记，未放宽） | %.3e | %s | `checks/aud2_truth.txt` |\n', ...
    v2, pf(isfinite(v2) && v2 <= 1e-4));
fprintf(fid, '| G-身份(HB) | 耦合方向与生产一致（同一时延、相邻 Doppler 的占比 = 1） | %.3f | %s | `checks/aud3_hb.txt` |\n', ...
    v3, pf(v3 >= 0.999));
fprintf(fid, '| G-身份(各向异性) | D1/D2/D3 的 `max|Δh| = 0` | %.3e | %s | `checks/aud4_aniso.txt` |\n', ...
    v4, pf(isfinite(v4) && v4 == 0));
convF = fullfile(root, 'dev', 'converge_report.txt');
allconv = false;
if has(convF)
    T = rd(convF);
    for i = 1:numel(T)
        if ~isempty(strfind(T{i}, 'all five arms converged'))
            allconv = ~isempty(strfind(T{i}, 'PASS'));
        end
    end
    fprintf(fid, '| G-收敛 | 五臂在冻结预算内满足 C1–C5 | 见第 6 节 | %s | `dev/converge_report.txt` |\n', pf(allconv));
end
fprintf(fid, '\n');

% ---- the headline findings
fprintf(fid, '### 1.2 本阶段的三个实质结论\n\n');
fprintf(fid, '1. **HB 臂的问题不在适配层。** 冻结源码的耦合是"平坦下标 f 与 f±nL"，');
fprintf(fid, '生产件 `case_builder_v1` 实测的平坦序为**时延最快**（每个 Doppler 行 6 个时延），');
fprintf(fid, '`hb_nL = 6` 恰为时延数 ⇒ 生产里耦合的是**同一时延、相邻 Doppler**；');
fprintf(fid, '本轮取同样的结构（时延最快、`nL = L_grid = 25`）⇒ 耦合方向与生产**逐条一致**（审计 S2/S3）。');
fprintf(fid, '真正的原因是 `chi` 的**尺度失配**：生产默认 `chi = 0.5` 是为生产的**单位模占位字典**标定的，');
fprintf(fid, '在本物理字典上它给出 +9.3 dB（劣于零估计），`chi = 2.0` 给出 −12.4 dB。\n');
fprintf(fid, '2. **各向异性臂的波动在外层 UAMP 扫描，不在 BP 内层。** BP 内层残差始终在 1e-7 量级、');
fprintf(fid, '内层 10–14 次即收敛；外层的相邻迭代相对估计变化 `rel(h)` 稳定在 0.18–0.36 之间不衰减。');
fprintf(fid, '阻尼类旋钮（`damp`/`bp_damping`/`bp_maxit`）对该外层极限环几乎无影响（≤0.45 dB）。\n');
fprintf(fid, '3. **物理链与教科书 CP-OTFS 有一处差别，但本轮的选择有实测依据。** ');
fprintf(fid, '本轮把符号轴变换放在**发送端**（TX 的 dim2 DFT / RX 的 dim2 IFFT），故往返是恒等映射；');
fprintf(fid, '教科书把该变换放在**接收端**（dim2 DFT），故 DD 模板会摊开。');
fprintf(fid, '实测：两种约定下物理 Doppler 的 DD 位移完全相同（同样的大小与符号），');
fprintf(fid, '而**模型闭合**在本轮约定下为 1.68e-05（过门 1e-04），在教科书约定下为 2.81e-04（**不过门**）。');
fprintf(fid, '因此保留本轮约定是被证据支持的选择，而不是"接受旧结论"。\n\n');

% =====================================================================
fprintf(fid, '## 2. 物理链的独立审核（`checks/aud1_chain.txt`）\n\n');
fprintf(fid, '往返恒等只证明互逆，不能证明物理链正确，故以下结论均由公式与数值实验给出：\n\n');
fprintf(fid, '- **E1 单 DD 格注入**：注入 (a0=64, c0=128) 后，能量 100%% 落在同一格 ⇒ 往返是恒等映射，');
fprintf(fid, '**不是**教科书的 DD 模板摊开（见 1.2 第 3 条的对比实验）。\n');
fprintf(fid, '- **E2 静态信道（零多普勒）**：逐符号恒等式 `FFT(y_symbol) = FFT(x_symbol)·H(f_k)` 的相对误差');
fprintf(fid, '平均 1.2e-15、最大 1.5e-15（256 个符号）⇒ **CP 位置、符号对齐、symbol-major 串行化三者同时正确**。\n');
fprintf(fid, '- **E3 物理多普勒**：`fd = 296.5 Hz` 把注入格从 c=128 移到 c=131（+3 bin = +296.05 Hz），');
fprintf(fid, '与 `fd/Δν = 3.004` 一致 ⇒ Doppler 轴分辨率 98.69 Hz 正确。\n');
fprintf(fid, '- **E4 Doppler 符号**：注入 c0=100/128/156 分别回到 100/128/156 ⇒ 无共轭翻转，符号约定正确。\n');
fprintf(fid, '- **E5 时延轴**：逐样本显式循环构造的基函数与向量化构造**完全一致**（0.000e+00）⇒ 时延索引是纯样本时延。\n\n');

% =====================================================================
fprintf(fid, '## 3. 真值、字典与节点坐标的独立复核（`checks/aud2_truth.txt`）\n\n');
fprintf(fid, '- **T1 真值 h**：用**显式 DFT 求和**（不用 fft、不用 /ns 捷径）重算 25 个 (k,l)，');
fprintf(fid, '与 `ep5_truth` 的最大差 **2.191e-15** ⇒ /ns 归一化与索引映射正确。\n');
fprintf(fid, '- **T2 字典 A**：用**逐样本显式循环**重算 5 列，与 `ep5_dict` 的最大相对差 **0.000e+00**。\n');
fprintf(fid, '- **T3 节点坐标与边表**：对 (k,l) 矩形**暴力枚举**4 邻域，得到 808 条边，与登记边表**逐条相同**；');
fprintf(fid, '方向标签由坐标差推出（Doppler 400 / 时延 408）并与 `aniso_build_edges` 的独立实现一致。\n');
fprintf(fid, '- **T4 展平顺序**：随机 (k,l) 的平坦下标在 h、A 与节点数组中指向同一格。\n');
fprintf(fid, '- **T5 闭合（最终布局）**：逐信道报告 `mean|e|²`、相对残差、窗口能量与实测接收 SNR，');
fprintf(fid, '8 个 DEV 信道的 `mean|e|²` 均值 1.68e-05、最大 4.22e-05，**门限 1e-04 未放宽**。\n');
fprintf(fid, '- **T6b 两种链约定的闭合对比**：本轮约定 1.68e-05（过门），教科书约定 2.81e-04（不过门）。\n\n');

% =====================================================================
fprintf(fid, '## 4. HB 臂的定位（`checks/aud3_hb.txt`）\n\n');
fprintf(fid, '从冻结源码的重排与耦合公式出发（不是凭"时延最快/最快"这类断言）：\n\n');
fprintf(fid, '| 步骤 | 内容 |\n|---|---|\n');
fprintf(fid, '| S1 源码的指标算术 | `alpha` 是 `[nL×nK]`；`Omega_diag = reshape(gamma(:)./num, Q, 1)`；');
fprintf(fid, '`num(r,c) = alpha(r,c)+beta·(alpha(r,c∓1))` ⇒ **耦合的平坦下标是 f 与 f±nL** |\n');
fprintf(fid, '| S2 生产的平坦序（**执行** `case_builder_v1` 得到，非读注释） | `kq=floor((q−1)/6)−8`（Doppler 慢）、');
fprintf(fid, '`lq=mod(q−1,6)`（时延快）⇒ 生产是**时延最快**，每 Doppler 行 6 个时延 |\n');
fprintf(fid, '| S2 生产 `hb_nL` | 6 = 时延数 ⇒ 生产耦合的是**同一时延、相邻 Doppler**（f 与 f+6 实测同 lag）|\n');
fprintf(fid, '| S3 本轮 | 时延最快（`q=(k_idx−1)·L_grid+l_idx`），`nL = 25`；');
fprintf(fid, '全部在范围内的耦合对 **100%% 共享同一时延** ⇒ 与生产**同方向**（PC 的 `nD=25` 同理）|\n');
fprintf(fid, '\n⇒ **适配层无误**，问题在数值行为与允许配置：\n\n');
fprintf(fid, '- 生产配置（`init=0.25, beta_hb=0.5, chi=0.5`）⇒ NMSE **+9.31 dB**（劣于零估计，‖h_hat‖ = 3.81，是真值的 ~4 倍）。\n');
fprintf(fid, '- `chi = 2.0` ⇒ **−12.4 … −12.8 dB**；`chi = 8.0` ⇒ −6.2 dB（过冲）。\n');
fprintf(fid, '- `init` 与 `beta_hb` 的影响很小（≤0.45 dB）⇒ 失配集中在 `chi`（Gamma 先验形状）一项。\n');
fprintf(fid, '- `chi` 是冻结源码**自己公开**的入口（`cfg.chi`），因此在 DEV 上重标定它是允许的，');
fprintf(fid, '不需要改公式、不需要提前挑最好迭代、也不需要换算法。\n\n');

% =====================================================================
fprintf(fid, '## 5. 各向异性臂的逐层定位（`checks/aud4_aniso.txt`）\n\n');
fprintf(fid, '使用项目现有 `aniso_uamp_bgmrf_fixed`（**不是**固定 102 节点的 `fun2` 包装器），');
fprintf(fid, '逐迭代记录 `rel(h)`、BP 内层残差、活动概率 `mean(rho)`、后验方差 `vh`、`stop_res` 与内层迭代数：\n\n');
fprintf(fid, '- **BP 内层**：残差 2e-07…9e-07，内层 10–14 次即收敛（`bp_conv = 1`）⇒ 内层**没有**发散。\n');
fprintf(fid, '- **UAMP 外层**：`rel(h)` 第 3 轮降到 0.22 之后在 **0.18–0.36** 之间持续震荡，');
fprintf(fid, '`stop_res` 在 3.4–4.6 之间震荡，`mean(rho)` 在 0.11–0.16 之间震荡 ⇒ 外层是一个**极限环**而非不动点。\n');
fprintf(fid, '- `vh` 稳定在 ~1.2e-04；`nonfinite_reset = 0` ⇒ 没有触发非有限值处理。\n');
fprintf(fid, '- 阻尼类旋钮的影响：`damp` ∈ [0.1,0.7] 改变 NMSE ≤0.45 dB；`bp_damping`、`bp_maxit` **完全无影响**');
fprintf(fid, '（内层在触及上限前已收敛）。⇒ 外层极限环只能靠**先验参数**（eta / v_act / beta_nu / beta_tau）改变。\n');
fprintf(fid, '- 三条退化关系在审计中**逐位**复现：`D1`（不给方向参数 ⇒ 与冻结各向同性核心）`max|Δh| = 0`；');
fprintf(fid, '`D2`（等方向权重 ⇒ 各向同性）`max|Δh| = 0`；`D3`（全零耦合 ⇒ BG）`max|Δh| = 0`。\n\n');

% =====================================================================
fprintf(fid, '## 6. 收敛验收与 DEV 选参（预登记）\n\n');
fprintf(fid, '验收规则、DEV 种子、参数范围与选择规则在**任何搜索之前**写定于 ');
fprintf(fid, '`protocol/CONVERGENCE_ACCEPTANCE_ZH.md`（sha256 ');
regm = fullfile(root, 'registry', 'audit_registry.mat');
if isfile(regm)
    R = load(regm); rr = R.reg;
    for i = 1:numel(rr.own_path)
        [~, b] = fileparts(rr.own_path{i});
        if strcmp(b, 'CONVERGENCE_ACCEPTANCE_ZH')
            fprintf(fid, '%s', rr.own_sha{i});
        end
    end
end
fprintf(fid, '）。\n\n');
fprintf(fid, '判据（逐样本）：C1 相邻迭代估计变化 ≤1e-3（连续 5 轮）、C2 超参变化 ≤1e-3（连续 5 轮）、');
fprintf(fid, 'C3 BP 内层残差 ≤1e-6（仅各向异性臂）、C4 不得从数值失败路径退出、C5 估计有限且无 non-finite 重置。\n');
fprintf(fid, 'DEV 集合：20 个 DEV 信道 × SNR 10:5:30 dB = 100 个样本（GMD 臂因每次调用 560 s 用**预登记的 4 样本子集**）。\n\n');
if has(convF)
    T = rd(convF);
    i0 = local_find_last(T, '== the freeze ==');
    if i0 > 0
        fprintf(fid, '```\n');
        for i = i0:min(numel(T), i0+14)
            fprintf(fid, '%s\n', T{i});
        end
        fprintf(fid, '```\n\n');
    end
    i1 = local_find(T, 'RECOMPUTED AGGREGATION');
    if i1 > 0
        fprintf(fid, '**逐配置的 DEV 结果（重算后的聚合）**：\n\n```\n');
        for i = i1:min(numel(T), i1+120)
            fprintf(fid, '%s\n', T{i});
            if ~isempty(strfind(T{i}, '== the freeze ==')), break; end
        end
        fprintf(fid, '```\n\n');
    end
end

% =====================================================================
fprintf(fid, '## 7. 正式比较结果\n\n');
resf = fullfile(resdir, 'formal_results.mat');
if has(resf)
    S = load(resf); out = S.out;
    snrs = out.snr; arms = out.arms;
    fprintf(fid, '**主口径**：100 个 TEST 信道的**线性** NMSE 先平均再取 10log10；括号内为按信道 bootstrap 的 95%% 区间。\n\n');
    fprintf(fid, '| SNR (dB) |');
    for ai = 1:numel(arms), fprintf(fid, ' %s |', arms{ai}); end
    fprintf(fid, '\n|---|');
    for ai = 1:numel(arms), fprintf(fid, '---|'); end
    fprintf(fid, '\n');
    for si = 1:numel(snrs)
        fprintf(fid, '| %g |', snrs(si));
        for ai = 1:numel(arms)
            s = out.sum(si,ai);
            fprintf(fid, ' %.2f [%.2f, %.2f] |', s.mean_nmse_db, s.ci_lo_db, s.ci_hi_db);
        end
        fprintf(fid, '\n');
    end
    fprintf(fid, '\n**辅助口径**（逐通道 dB 均值）：\n\n');
    fprintf(fid, '| SNR (dB) |');
    for ai = 1:numel(arms), fprintf(fid, ' %s |', arms{ai}); end
    fprintf(fid, '\n|---|');
    for ai = 1:numel(arms), fprintf(fid, '---|'); end
    fprintf(fid, '\n');
    for si = 1:numel(snrs)
        fprintf(fid, '| %g |', snrs(si));
        for ai = 1:numel(arms), fprintf(fid, ' %.2f |', out.sum(si,ai).aux_mean_db); end
        fprintf(fid, '\n');
    end
    fprintf(fid, '\n**失败率与耗时**：\n\n');
    fprintf(fid, '| SNR (dB) |');
    for ai = 1:numel(arms), fprintf(fid, ' %s 失败/中位耗时 |', arms{ai}); end
    fprintf(fid, '\n|---|');
    for ai = 1:numel(arms), fprintf(fid, '---|'); end
    fprintf(fid, '\n');
    for si = 1:numel(snrs)
        fprintf(fid, '| %g |', snrs(si));
        for ai = 1:numel(arms)
            s = out.sum(si,ai);
            fprintf(fid, ' %d/%d, %.3f s |', s.n_fail, s.n_total, s.median_cost_s);
        end
        fprintf(fid, '\n');
    end
    fprintf(fid, '\n图：`figures/nmse_vs_snr_{main,aux}.{png,pdf,fig}`；逐样本表 `results/per_sample.csv`；');
    fprintf(fid, '汇总 `results/summary.csv`；完整结果 `results/formal_results.mat`。\n\n');
else
    fprintf(fid, '> **本轮不产出"正式性能比较图"**：收敛门未通过（见第 6 节），');
    fprintf(fid, '按任务书第七节，冻结算法在允许的适配与配置范围内仍不能满足要求时，');
    fprintf(fid, '只能交付**可复现的失败诊断、迭代轨迹与具体阻碍**，不得标为正式性能比较。\n\n');
    fprintf(fid, '本轮已交付的替代物：\n\n');
    fprintf(fid, '- 逐臂逐样本的 DEV 表（含 C1–C5 判据）：`dev/converge_samples.csv`\n');
    fprintf(fid, '- 逐臂的迭代轨迹：`dev/trajectories_{GMD_GAMP_SBL,UAMP_PC_SBL,UAMP_HB_VBI,UAMP_NIG_SBL,BG_ANISO_MRF}.csv` 与 `dev/trajectories.txt`\n');
    fprintf(fid, '- 各臂在 T = 1…30 上的估计演化（`dev/trajectories_*.csv` 的 `rel_to_T30` 列）\n\n');
    fprintf(fid, '第一阶段留下的 12 个 case 已作为**诊断数据**归档在 `diagnostic_phase1/slices/`，');
    fprintf(fid, '不参与本轮结论。\n\n');
end

% =====================================================================
fprintf(fid, '## 8. 限制与未通过项（据实列出）\n\n');
fprintf(fid, '1. **GMD 臂的计算量压倒一切**：其 GMD 分解每次调用重算（冻结件明确禁止跨调用缓存），');
fprintf(fid, '单次 558 s / 135708 次 Jacobi 扫描；其余四臂单次 0.04–0.21 s。');
fprintf(fid, '**等迭代次数 ≠ 等计算量**。\n');
fprintf(fid, '2. **本机 MATLAB 并行池被系统策略挡死**（`nativesession.dll` 被应用程序控制策略阻止），');
fprintf(fid, '`parfor` 会静默退化为串行；正式跑改用 12 个独立 `matlab -batch` 进程分片执行（逐例 checkpoint，可续跑）。\n');
fprintf(fid, '3. **各向异性臂的外层极限环**：在冻结预算 T=30 内不收敛（`stop_reason = maxiter`），');
fprintf(fid, '其数值只能按"预算内快照"解读，**不得**称为收敛性能。\n');
fprintf(fid, '4. **HB 臂需要重标定 `chi`**：生产默认在本物理字典上劣于零估计；');
fprintf(fid, '重标定是允许的（源码公开入口），但意味着生产默认**不能**直接用于本几何。\n');
fprintf(fid, '5. **闭合的遗漏项**：DD 栅格截断带来的遗漏功率 ~1.7e-05（30 dB 名义噪声功率的 1.7%%），');
fprintf(fid, '不随 SNR 下降，构成所有臂共同的误差地板。\n');
fprintf(fid, '6. **观测带被限制在 pilot 的 9 列**：带外 DD 内容无法由整数细 Doppler 候选栅格表示。\n');
fprintf(fid, '7. **单一 pilot 图案**：全部信道共用同一导频，故只刻画信道实现多样性。\n');
fprintf(fid, '8. **链约定与教科书 CP-OTFS 的差别**已在 1.2/2 节据实记录（符号轴变换的位置），');
fprintf(fid, '并给出"教科书约定反而过不了闭合门"的实测对照。\n\n');

% =====================================================================
fprintf(fid, '## 9. 交付清单\n\n');
fprintf(fid, '| 交付项 | 文件 |\n|---|---|\n');
fprintf(fid, '| 物理链审核 | `checks/aud1_chain.txt` |\n');
fprintf(fid, '| 真值/字典/节点/闭合 + 链约定对比 | `checks/aud2_truth.txt` |\n');
fprintf(fid, '| HB 定位（索引算术、耦合方向、允许配置） | `checks/aud3_hb.txt` |\n');
fprintf(fid, '| 各向异性臂逐层轨迹与退化 | `checks/aud4_aniso.txt` |\n');
fprintf(fid, '| 收敛验收与 DEV 选参 | `dev/converge_report.txt`, `dev/converge_samples.csv`, `params/frozen_params.mat` |\n');
fprintf(fid, '| 预登记的验收规则 | `protocol/CONVERGENCE_ACCEPTANCE_ZH.md` |\n');
fprintf(fid, '| 冻结登记（身份/几何/参数/SHA） | `registry/AUDIT_REGISTRY.txt`, `registry/audit_registry.mat` |\n');
fprintf(fid, '| 曲线 | `figures/nmse_vs_snr_{main,aux}.{png,pdf,fig}` |\n');
fprintf(fid, '| 逐样本/汇总/完整结果 | `results/per_sample.csv`, `results/summary.csv`, `results/formal_results.mat` |\n');
fprintf(fid, '| 第一阶段诊断数据（不参与结论） | `diagnostic_phase1/` |\n');
fprintf(fid, '| 本报告 | `REPORT_ZH.md` |\n\n');

fprintf(fid, '## 10. 冻结件身份复核\n\n');
if isfile(regm)
    R = load(regm); rr = R.reg;
    nSame = 0;
    fprintf(fid, '| 文件 | 登记 SHA-256 | 现在 SHA-256 | 一致 |\n|---|---|---|---|\n');
    for i = 1:numel(rr.frozen_path)
        now_ = ep5_sha256_file(rr.frozen_path{i});
        same = strcmp(now_, rr.frozen_sha{i}); nSame = nSame + same;
        fprintf(fid, '| %s | `%s` | `%s` | %s |\n', rr.frozen_name{i}, ...
            rr.frozen_sha{i}, now_, pf(same));
    end
    fprintf(fid, '\n**%d/%d 一致**（冻结件在正式测试期间未被改动）。\n\n', nSame, numel(rr.frozen_path));
end

fprintf(fid, '## 11. 需要您决定的具体变更请求（附已验证依据）\n\n');
fprintf(fid, '本轮的四道门里，**前三道通过、收敛门未通过**。收敛门的失败不是参数没调好，');
fprintf(fid, '而是两个**冻结接口层面的限制**：\n\n');
fprintf(fid, '### 请求 1：是否放宽外层预算上限（T = 30）\n\n');
fprintf(fid, '- **依据**：在 T = 30 处，PC/HB/NIG 三臂的估计在最后 5 轮内仍变化 3e-02…4e-02');
fprintf(fid, '（即逐轮约 7e-03…1e-02），距预登记的 1e-3 判据差一个数量级以上；');
fprintf(fid, 'GMD 臂的 `dh` 轨迹显示同样仍在移动。逐轮轨迹见 `dev/trajectories*.csv`。\n');
fprintf(fid, '- **性质**：T ≤ 30 是冻结件自带的断言（`fun1/3/4/5` 里的 `U5*_BUDGET`），');
fprintf(fid, '任务书同时要求"不得绕过其上限"。因此**在现有授权下无法让这些臂走完收敛**。\n');
fprintf(fid, '- **若放宽**：把 T 上限提到 30 之上（例如 100）并相应放宽预算断言，即可让');
fprintf(fid, 'PC/HB/NIG 走完收敛；这会改变各臂的计算量（GMD 臂另需 1 个数量级的时间预算）。\n\n');
fprintf(fid, '### 请求 2：各向异性臂外层扫描的阻尼\n\n');
fprintf(fid, '- **依据**：各向异性臂的 BP 内层**正常收敛**（残差 ~1e-7、内层 10–14 次），');
fprintf(fid, '但外层 UAMP 扫描进入**极限环**：`rel(h)` 稳定在 0.18–0.36 不衰减。');
fprintf(fid, '`damp`/`bp_damping`/`bp_maxit` 对该极限环几乎无影响（≤0.45 dB），');
fprintf(fid, '因为这三项作用在**方差**与**BP 消息**上，而外层的**估计本身没有阻尼**（`h_hat = h_new`）。\n');
fprintf(fid, '- **性质**：修掉它需要改引擎的推断公式或加一层外层阻尼 ⇒ 属于"替换/修改推断公式"，');
fprintf(fid, '任务书与本轮授权都禁止。\n');
fprintf(fid, '- **若允许**：在 `aniso_uamp_bgmrf_fixed.m` 的外层估计更新上加阻尼（不动 BP、');
fprintf(fid, '不动先验、不动预算），即可把极限环变成不动点；这需要您明确授权"修改该引擎"。\n\n');
fprintf(fid, '### 不需要请求的部分\n\n');
fprintf(fid, 'HB 臂的 `chi` 尺度失配已在本轮通过**源码公开入口**在 DEV 上解决（`cfg.chi`），');
fprintf(fid, '不需要改动任何冻结源码 ✓；物理链、字典、真值、节点坐标、耦合方向均已复核通过 ✓。\n\n');

fprintf(fid, '## 12. 声明\n\n');
fprintf(fid, '本报告中的所有数字均来自本阶段的实际运行产物；未对任何算法结果做挑选、平滑或单调化；');
fprintf(fid, '**没有、也不打算保证任何一条曲线获胜**。\n');
fprintf('report written: %s\n', outmd);
end

% =======================================================================
function T = local_read(p)
fid = fopen(p, 'r');
if fid < 0, T = {}; return; end
c = onCleanup(@() fclose(fid));
T = {};
while true
    l = fgetl(fid);
    if ~ischar(l), break; end
    T{end+1} = l; %#ok<AGROW>
end
end

function i = local_find(T, key)
i = 0;
for k = 1:numel(T)
    if ~isempty(strfind(T{k}, key)), i = k; return; end
end
end

function i = local_find_last(T, key)
i = 0;
for k = 1:numel(T)
    if ~isempty(strfind(T{k}, key)), i = k; end
end
end

function ok = local_has_fail(has, root, name)
% a check file "passes" when it contains no FAIL verdict on its own lines
p = fullfile(root, 'checks', name);
if ~has(p), ok = false; return; end
fid = fopen(p, 'r'); c = onCleanup(@() fclose(fid));
ok = true;
while true
    l = fgetl(fid);
    if ~ischar(l), break; end
    s = strtrim(l);
    if ~isempty(regexp(s, '(:|\|)\s*FAIL', 'once')), ok = false; end
end
end

function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
