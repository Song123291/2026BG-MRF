# 实验任务卡：MRF 收益机制受控对照实验（六臂）

| 项 | 值 |
|---|---|
| experiment_id | `EXP-20261112-MRF-GAIN-MECH` |
| algorithm_version | `ALG-MRF-GAIN-MECH-v1.0` |
| 原始轮次目录 | `04_experiments/executed/MRF_GAIN_MECHANISM_20261112`（项目根目录） |
| 日期 | 2026-11-12 |
| 授权级别 | CONFIRM（研究者要求做受控机制实验） |
| 当前状态 | **EXECUTED**（已运行，**证据尚未按本协议核验**） |

> **登记说明**：本条目为 2026-11-13 初始化时回溯登记。原始轮次的协议 `PROTOCOL.md`
> **在结果产生前**写定（Locked design），这一点在设计上满足「执行前冻结」。
> 但该轮**没有** `checks.txt` 式的独立复核判决文件，也没有身份清单/种子登记，
> 因此按本协议只能定为 `EXECUTED`，**不是** `VERIFIED`。见 `OI-003`。

## 1. research_purpose

区分 MRF 相对独立 BG 的线性 NMSE 收益中，有多少来自**邻接结构**、多少来自活动率与幅度先验的**标量校准**。
动机：Zhang et al., ICCS 2018。

## 2. algorithm_version

`ALG-MRF-GAIN-MECH-v1.0` — 见 `00_research/ALGORITHM_BASELINE.md`。

## 3. hypothesis

在**同一观测算子**内、同一似然与同一数值策略下，MRF 相对「活动率与幅度已标量校准」的 BG
仍有正增益 ⇒ 增益不**全部**可由标量先验校准解释；且在**打乱邻接**场景该增益消失
⇒ 收益确实依赖邻接携带的信息。

## 4. baselines

| 对照臂 | 身份 | 配置来源 |
|---|---|---|
| `PAPER_MRF` | 论文 alpha=beta=0.4, variance=1 | `PROTOCOL.md` Locked design |
| `BG_SAME_UNARY` | 同 unary 场的独立 BG | 同上 |
| `BG_MARGINAL_MATCH` | 同逐节点先验 BP 边缘的独立 BG | 同上 |
| `BG_TRAIN_CAL` | 训练信道上标定过的 BG | 同上 |
| `MRF_TRAIN_CAL` | alpha 标定到同一训练活动率与方差的 MRF | 同上 |
| `MRF_WRONG_EDGES` | 固定随机置换图的 MRF（**负控制**） | 同上 |

## 5. controlled_variables

| 变量 | 取值 | 固定/变动 |
|---|---|---|
| 观测 / 复噪声方差 / 迭代数 / 变换 / 数值策略 | 六臂完全一致 | 固定 |
| 噪声校准 | 按**逐观测样本能量**，不用有争议的论文 SNR 标签 | 固定 |
| `beta` | 0.4 | 固定 |
| 场景 | 7 个（人工聚簇 / 打乱 / ETU9 三变体 / 项目 TDL-C / 项目打乱） | **变动** |
| SNR | −10 / 0 / 10 dB | **变动** |
| 实验类型 | AWGN（隔离 Module B）/ 全导频 Turbo（反馈） | **变动** |

## 6. parameters

见 `config_snapshot.yaml`。逐场景的标定量（`alpha_cal`、`train_sd2`、`train_rho`）在
`results_full/configs.csv`（42 行 = 7 场景 × 6 臂）。

## 7. metrics

| 指标 | 定义 | 单位 | 正方向 | 归一化基准 |
|---|---|---|---|---|
| 线性 NMSE | `sum |x - xhat|^2 / sum |x|^2` | 1 | 越小越好 | 逐场景真值 |
| NMSE_dB | `10*log10(NMSE)` | dB | 越小越好 | 同上 |
| 配对增益 | `NMSE_dB(control) - NMSE_dB(treatment)` | dB | **正=有利 MRF** | 同信道配对 |
| `excess` | `P(邻点活跃｜本点活跃) − P(活跃)` | 1 | 越大越有结构 | K99 掩模 |
| `K99` | 承载 99% 能量的最小格点数（**非**物理路径数） | 格 | — | — |

## 8. statistics

- 配对比较（同信道实例上比较两臂），配对 bootstrap，2000 次重采样，逐条件 95% 区间；
- 区间为**逐点**（pointwise），**非**族系显著性结论；不跨场景池化；
- 失败配对数逐条记录（`failed_pairs`），不丢弃。

## 9. expected_output

- 类型与数量：7 场景 × 2 实验 × 3 SNR × 6 主臂 × 16 信道 = **4032 槽位**，另加 672 个静态概率对照槽位；
- 落盘：`results_full/samples.csv`（4032 行）、`paired_gains.csv`、`configs.csv`、`feature_summary.csv`、
  `channel_features.csv`、`secondary_profile_gains.csv`、`run.log`、`source_sha256.csv`。

## 10. completion_criteria（可机检）

- [ ] 4032 主槽位全部有限（非有限计数 = 0）；
- [ ] `failed` 总数 = 0，`rejected` 总数 = 0；
- [ ] `BP 预算 150` 下未收敛计数如实记录；
- [ ] 配对增益表覆盖全部条件并带区间；
- [ ] 代码逐文件 SHA-256 落盘（`source_sha256.csv`）。

> **实际达成**：4032 行、failed=0、rejected=0、非有限=0；BP 未收敛计数 **7207**（预算内近似，已如实记录）。

## 11. risks

| 风险 | 类型 | 影响 | 缓解 |
|---|---|---|---|
| 与论文实现的等价性依赖 Eq.15 等赔率空腔消息**约定** | 理论 | 绝对电平不可比 | 声明为有限网格实现（TIV-003） |
| 单音多普勒是**镜面研究近似**，非完整经典衰落 | 物理 | ETU 场景结论外推受限 | 增设 `ETU9_CLASSICAL_TF` 场景（TIV-004） |
| 逐节点概率对照是冒烟后**追加**的二次探索 | 统计 | 非原锁定设计 | 单列报告（TIV-005） |
| 项目信道是**已暴露的探索性数据** | 公平性 | 不能当生产评估集 | 协议中显式声明 |
| BP 未收敛 7207 次 | 数值 | 后验为预算内近似 | 不宣称精确后验 |

## 12. impact_on_existing

- 不作废既有 claim（新增受控机制证据）。
- 该轮**不**回答六臂生产排名问题。

## 13. dependencies

- Zhang et al., ICCS 2018（动机）；`focus_bp2d.m` 与项目 `tud_bp` 的等价性检查。

## 14. scope_limits

- 适用：7 个场景 × SNR {−10, 0, 10} dB × 16 信道的受控对比。
- 不适用：论文 Fig.4/5 绝对电平、生产 MCL 估计器性能、真实物理场景泛化。

## 15. authorization

- 级别：CONFIRM
- 依据：研究者要求「受控机制实验」；协议 `PROTOCOL.md` 在结果前写定。
- 边界：协议自陈「NOT a claim to reproduce published Fig.4/5」。

---

## 执行记录

| 日期 | 状态 | 说明 |
|---|---|---|
| 2026-11-12 | PLANNED→IN_PROGRESS→IMPLEMENTED→EXECUTED | 协议先冻结 → 实现 → 冒烟 → 完整运行 |
| 2026-11-13 | EXECUTED | 初始化回溯登记：核对 4032 行、failed=0、非有限=0、代码哈希落盘；**未**按本协议复跑独立复核 ⇒ 不提升为 VERIFIED |
