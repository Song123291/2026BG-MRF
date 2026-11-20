# 物理 EVA 四算法诊断比较 —— 交付说明

**这是"预算受限诊断比较"，不是正式性能比较，也不是已收敛结果，更不是 100 信道比较。**

轮次：`EVA_PQ_AUDIT_20261029`（审计阶段）
数据源：`<WORKTREE>\eva_pq_audit_20261029\results\slice_*.mat`（**只读复用，未重跑求解器**）
本目录：`<WORKTREE>\eva_pq_four_arm_audit_20261030`
规模：**20 个 TEST 信道 × 7 个 SNR 点 × 4 臂 = 560 条臂次记录，全部存在，数值失败 0 条**
（对照：五臂交付 `eva_pq_plot_delivery_20261030` 为 700 条；BG+各向异性MRF 的 140 条仍完整保留在原始切片与五臂交付中，本图只是不画它。）

---

## 1. 交付文件

| 文件 | 内容 |
|---|---|
| `nmse_vs_snr_four_arm.png` / `.pdf` / `.fig` | 四算法 NMSE–SNR 图（主口径：先平均线性 NMSE 再取 10log10；带按信道 bootstrap 95% 区间带） |
| `per_sample_four_arm.csv` | 逐样本表：每行一个 (信道, SNR, 臂)，含 ok、**重算的** NMSE(线性/dB)、与原存储列的对照、iters、stop_reason、耗时、实测接收 SNR、sigma2、错误串 |
| `summary_four_arm.csv` | 汇总表：每行一个 (SNR, 臂)，含实际信道数、**数值失败**与**非有限**分别计数、主口径均值、bootstrap 区间、辅助口径、耗时 |
| `plot_data_four_arm.mat` | 绘图数据（曲线、区间、汇总、实测接收 SNR、参数、几何、来源核对结果） |
| `AUDIT_TABLE_ZH.md` | **中文逐臂审计表**：身份与参数 / 公式核对 / 几何适配 / 数值检查 / 收敛状态 / 发现的问题与修复 |
| `PROVENANCE_FOUR_ARM.txt` | 数据来源、参数、种子、几何、冻结件 which 路径与 SHA-256、失败统计 |
| `checks/audit_arm_sources.txt` | 逐臂源码审计原始输出（身份 SHA、配置字段是否被忽略、公式核对、匹配模型控制） |
| `CHANNEL_FIG_AUDIT_ZH.md` | **信道图审计与修正说明**（2026-11-02）：已交付的 `channel_dd_structure.*` / `channel_full_dd_heatmap.*` 有 8 处问题，修正版为 `channel_dd_truth.*` 与 `channel_structure_corrected.*` |
| `channel_dd_truth.png` / `.pdf` / `.fig` / `.mat` | **修正版信道图**（6 面板：信道 (Doppler,lag) 剖面 / 帧 DFT Doppler 谱 / 含信道的 DD 模板 / 观测设计 / 接收栅格 / pilot-only 对照） |
| `channel_structure_corrected.png` / `.pdf` / `.fig` / `.mat` | **修正版信道结构图**（信道本身的正确画法：系数域 + 全帧 DFT 分母 + \|h_true\|） |

> 旧图 `channel_dd_structure.*` 与 `channel_full_dd_heatmap.*` **按原样保留**（未覆盖、未删除），
> 仅供对照；请以 `channel_dd_truth.*` 为准。

## 2. 可复现入口（都不重跑求解器）

```matlab
% 只从已保存的数据重画图
addpath('<WORKTREE>/eva_pq_audit_20261029/scripts');
replot_four_arm('<WORKTREE>/eva_pq_four_arm_audit_20261030');

% 从切片重新合并 + 重算统计 + 重画图（同样不跑求解器）
addpath('<WORKTREE>/eva_pq_audit_20261029/scripts');
audit_four_arm('<WORKTREE>/eva_pq_audit_20261029', ...
               '<WORKTREE>/eva_pq_four_arm_audit_20261030');
```

## 3. 统计口径（严格按要求）

- 横轴：**导频符号能量参考 SNR**，0:5:30 dB；噪声 `sigma2 = 10^(−SNR/10)`；
  **实测接收 SNR 单独保存**（`per_sample_four_arm.csv` 的 `meas_snr_db`、`plot_data_four_arm.mat` 的
  `measured_snr_dB`），**不用于横轴**。
- 纵轴：`10log10(mean(NMSE_linear))` —— **先对线性 NMSE 按信道取平均，再取 10log10**；
  绝不**对 dB 值再次取对数**。
- 区间：按**信道**重采样的 bootstrap 95%（2000 次，种子 918273645）。
- 使用**固定预算 T=30 的最终迭代**：不挑最好迭代、不剔除差样本、不平滑、不强制单调、不调整排名。
- 每个比较样本共享同一 A、同一 Y、同一 sigma2、同一真值与同一系数顺序（case 一次构造后分发给五臂；
  字典与信道无关，全局同一 A）。
- 失败样本保留在逐样本表里；无法计算的点保留缺口并在图注注明数量（本次 0 个缺口）。

## 4. 逐臂判定（摘要，详见 `AUDIT_TABLE_ZH.md`）

| 臂 | 身份 | 预算 | 数值 | 收敛 |
|---|---|---|---|---|
| GMD-GAMP-SBL | 正确（`fun1_gmd_gamp_sbl_v2.m`，SHA 见审计表） | 合法 T=30 | 通过（140 条，0 失败） | **未通过**（C1=5.7e-03 > 1e-3，`maxiter`） |
| UAMP-PC-SBL | 正确（`fun3_pcprior_uamp_v2.m`） | 合法 T=30 | 通过（140 条，0 失败） | **未通过**（C1=4.3e-02，恒 `fixed-budget-end`） |
| UAMP-HB-VBI | 正确（`fun4_hbprior_uamp_v2.m`） | 合法 T=30 | 通过（140 条，0 失败） | **未通过**（C1=7.0e-02，恒 `fixed-budget-end`） |
| UAMP-NIG-SBL | 正确（`fun5_nigprior_uamp_v2.m`） | 合法 T=30 | 通过（140 条，0 失败） | **未通过**（C1=1.6e-02，恒 `fixed-budget-end`） |

「返回有限数值」**不等于**「已经收敛」：四臂的数值检查全部通过，收敛门全部未通过。

## 5. 本图采用的 DEV 冻结配置（与生产默认的差别与依据）

| 臂 | 生产默认 | 本图使用 | 依据 |
|---|---|---|---|
| GMD | a=1, b=1e-8, c=1, d=1e-8, damping=0.1 | a=1, **b=1e-6**, c=1, d=1e-8, damping=0.1 | DEV 上按"线性 NMSE 均值"选（b=1e-6 比 1e-8 好 0.014 dB）；**未看 TEST 曲线调参** |
| PC | nD=6, beta=0.5, b=0.01 | **nD=25**, **beta=2**, **b=0.001** | nD=25=L_grid（时延数），与生产"nD=时延数"的结构对应；beta/b 由 DEV 选 |
| HB | nL=6, init=0.25, beta_hb=0.5, **chi=0.5** | **nL=25**, init=0.25, **beta_hb=0**, **chi=2** | nL=25=L_grid，与生产"nL=时延数"对应；生产 chi=0.5 是按生产的单位模占位字典标定的，在本物理字典上给出 +9.3 dB（劣于零估计），DEV 重标定为 chi=2；**未看 TEST 曲线调参** |
| NIG | nu=1, **theta=0.01**, kappa=0.3 | nu=1, **theta=0.1**, kappa=0.3 | theta 由 DEV 选；**未看 TEST 曲线调参** |

HB 臂本图 `beta_hb = 0`（DEV 最优，两层块耦合关闭）；保留耦合的 `beta_hb = 0.5` 只差 0.32 dB，
该事实已在审计表中**明确标注**。

## 6. 数值失败 vs 收敛失败

- **数值失败**：0 条（估计全部有限、无 non-finite 重置、无异常抛出）。
- **收敛失败**：560 条**全部**（四臂在 T=30 末都未满足 C1；PC/HB/NIG 是固定预算臂、`stop_reason` 恒为
  `fixed-budget-end`、估计仍在漂移；GMD 为 `maxiter`）。
