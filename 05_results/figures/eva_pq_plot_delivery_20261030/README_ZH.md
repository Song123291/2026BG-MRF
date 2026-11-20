# 物理 EVA 五算法诊断比较 —— 交付说明

**这是"预算受限诊断比较"，不是正式性能比较，也不是已收敛结果，更不是 100 信道比较。**

轮次：`EVA_PQ_AUDIT_20261029`（审计阶段）｜数据源：`<WORKTREE>\eva_pq_audit_20261029\results\slice_*.mat`
本目录：`<WORKTREE>\eva_pq_plot_delivery_20261030`
规模：**20 个 TEST 信道 × 7 个 SNR 点 × 5 臂 = 700 条臂次记录，全部完成，失败 0 条**。

---

## 1. 图与数据文件

| 文件 | 内容 |
|---|---|
| `nmse_vs_snr_diagnostic.png` / `.pdf` / `.fig` | **主口径**：五算法 NMSE–SNR 曲线 + 按信道 bootstrap 95% 区间带 |
| `nmse_vs_snr_diagnostic_aux.png` / `.pdf` / `.fig` | **辅助口径**：逐信道 dB 均值 |
| `per_sample_diagnostic.csv` | 逐样本表：每行一个 (信道, SNR, 臂)，含 ok / NMSE(线性) / NMSE(dB) / 迭代数 / stop_reason / 耗时 / 实测接收 SNR / 错误串 |
| `summary_diagnostic.csv` | 汇总表：每行一个 (SNR, 臂)，含实际信道数、失败数、主口径均值、bootstrap 区间、辅助口径、耗时 |
| `plot_data_diagnostic.mat` | 绘图数据（曲线、区间、汇总、实测接收 SNR、参数、几何） |
| `PROVENANCE.txt` | 数据来源、参数、种子、几何、冻结件 which 路径与 SHA-256、失败统计 |

**重出图入口（不重跑任何求解器）**：

```matlab
addpath('<WORKTREE>/eva_pq_audit_20261029/scripts');
replot_from_saved('<WORKTREE>/eva_pq_plot_delivery_20261030');
```

数据更新后（例如缺失样本补齐）重新合并出图：

```matlab
addpath('<WORKTREE>/eva_pq_audit_20261029/scripts');
deliver_merge_and_plot('<WORKTREE>/eva_pq_audit_20261029', ...
                       '<WORKTREE>/eva_pq_plot_delivery_20261030');
```

## 2. 统计口径（严格按要求）

- 横轴：**导频符号能量参考 SNR**，0:5:30 dB；噪声定义 `sigma2 = 10^(−SNR/10)`；
  **实测接收 SNR 单独保存**（`per_sample_diagnostic.csv` 的 `meas_snr_db` 列、`plot_data_diagnostic.mat`
  的 `measured_snr_dB`），**不用于横轴**。
- 纵轴：`10log10(mean(NMSE_linear))` —— **先对线性 NMSE 按信道取平均，再取 10log10**；
  **绝不**对 dB 值再次取对数。
- 区间：按**信道**重采样的 bootstrap 95% 区间（2000 次，种子 918273645）。
- 使用**固定预算 T=30 的最终迭代**结果：不挑最好迭代、不剔除差样本、不平滑、
  不强制单调、不调整算法排名。
- 失败样本保留在逐样本表里（`ok=0` 与错误串），无法计算的点**保留缺口**并在图注注明数量。
  本次合并的 360 条臂次记录中**失败数为 0**。
- 每个比较样本共享同一 A、同一 Y、同一噪声方差（由 `ep5_case` 一次性构造后分发给五臂）。

## 3. 使用的算法与参数（冻结件，未做任何改动）

| 臂 | 冻结文件 | 本次使用的参数（DEV 选出） |
|---|---|---|
| GMD-GAMP-SBL | `fun1_gmd_gamp_sbl_v2.m` | a=1, b=1e-6, c=1, d=1e-8, damping=0.1, T=30 |
| UAMP-PC-SBL | `fun3_pcprior_uamp_v2.m` | beta=2, b=0.001, nD=25, T=30 |
| UAMP-HB-VBI | `fun4_hbprior_uamp_v2.m` | init=0.25, beta_hb=0, chi=2, nL=25, T=30 |
| UAMP-NIG-SBL | `fun5_nigprior_uamp_v2.m` | nu=1, theta=0.1, kappa=0.3, T=30 |
| BG+各向异性 MRF | `aniso_uamp_bgmrf_fixed.m`（**不是** 102 节点 fun2 包装器） | v_act=0.012, eta=0.2, beta_nu=0.45, beta_tau=0.05, mode=C_explicit, T=30 |

几何：候选栅格 k=−8…+8 × l=0…24（Q=425，节点序 `q=(k_idx−1)·L+l_idx`，时延最快），
观测 P=256（P<Q），pilot 带 9 列，观测设计 random（种子 261029701）。
信道种子：TEST 段 261029501…261029600；噪声种子 `921029500 + (c−1)·7 + (s−1)`。
**未修改任何冻结算法、推断公式、物理参数、先验配置或预算。**

## 4. 收敛限制（为什么只能给诊断图）

收敛验收（预登记规则 C1–C5，见审计目录 `protocol/CONVERGENCE_ACCEPTANCE_ZH.md`）在 DEV 上
对**五个臂全部未通过**，因此本图明确标注为"固定预算快照"：

| 臂 | C1：最后 5 轮估计变化（判据 ≤1e-3） | C2：超参变化（≤1e-3） | C3：BP 内层残差（≤1e-6） | 判定 |
|---|---|---|---|---|
| GMD-GAMP-SBL | 5.7e-03 | 固定 | — | FAIL |
| UAMP-PC-SBL | 4.3e-02 | 4.8e-03 | — | FAIL |
| UAMP-HB-VBI | 7.0e-02 | 1.0e+00 | — | FAIL |
| UAMP-NIG-SBL | 1.6e-02 | 1.4e-02 | — | FAIL |
| BG+各向异性 MRF | 3.7e-01 | 2.0e-01 | **1.0e-06（通过）** | FAIL |

即：PC/HB/NIG 在冻结预算 T=30 的末端**估计仍在漂移**（上限 T=30 是冻结件自带断言）；
各向异性臂的 **BP 内层正常收敛**（C3 通过），但**外层 UAMP 扫描进入极限环**
（相邻迭代相对估计变化稳定在 0.18–0.36 不衰减），且 `damp`/`bp_damping`/`bp_maxit`
对��极限环几乎无影响（这三项作用在方差与 BP 消息上，外层**估计本身没有阻尼**）。

逐迭代轨迹：`<WORKTREE>\eva_pq_audit_20261029\dev\trajectories*.csv` 与 `dev\trajectories.txt`。

## 5. 失败比例

本次合并：**20 个信道 × 7 个 SNR 点 × 5 臂 = 700 条臂次记录，失败 0 条（0.00%）**；
各 SNR 点的实际信道数均为 20（完整，见 `summary_diagnostic.csv` 与图注）。
