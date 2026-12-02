# EXP-20261128-MD-EXP001-REPAIR — 任务卡

> 本卡是**执行前的契约**。冻结后不得再改任何字段；改卡 ⇒ 退回 `PLANNED` 或新建实验 ID，并写 `CHANGELOG.md`。
> 状态：**PLANNED**（正式执行尚未开始）
> 上游：本卡承接 `07_documents/MD-EXP-001_P0审核报告与任务卡草案_20261127.md`（P0 审核）与
> `07_documents/MD-EXP-001_P1整改收口实施方案与执行指令_20261128.md`（整改方案）。

---

## 1. `experiment_id`

`EXP-20261128-MD-EXP001-REPAIR`

被审轮次（**只读**）：`EXP-20261127-MD-EXP001`（身份 `044f312c8aad26708dcf721741911b9ebb8ed26892b8470a02b5d70debadde46`）。

## 2. `research_purpose`

**把 MD-EXP-001 的 P1 从"自报 59/59 全绿"改造成"按原判据逐条、可复算、独立可判"的整改轮**：
（i）把 P0 审核的原判据**逐字**固定下来并按它判决，任何失败不得被辅助证据抵消；
（ii）补上工程内**未做**的部分（全局双射证书、约束耦合梯度的非最优点检查、BP 先验边际误差随 κ 的曲线）；
（iii）把资源门（单核、进程内存）按**实测**口径判决。

**不**回答"边际匹配能否提高 NMSE"（那是 MD-EXP-002 的问题，本轮不做）。

## 3. `algorithm_version`

`ALG-MD-EXP001-REPAIR-v1.0`（先验层证书的**整改**实现；仍无估计器、无观测模型、无 NMSE）。
基线表：`ALG-MD-EXP001-P1-v1.0`（被审轮次，见 `00_research/ALGORITHM_BASELINE.md`）。

## 4. `hypothesis`

**预登记的假设**在 `config_snapshot.yaml` 的 `hypotheses:` 段（**逐字**承接被审轮次的冻结快照的 14 条，
另加 E2-H4 与 E3-H3 两条；`expect` 字段是预登记的预测，只允许记录测到了什么，**不允许改判据**）。

方向词一律绑定"固定的是哪一个量"（`fixed_quantities`）：**固定 Ising 外场** / **固定 0/1 外场** / **固定逐节点边际**。

新增两条的预登记陈述：

| id | 陈述（摘要，全文见快照） | expect |
|---|---|---|
| `E2-H4` | 固定 β 时 `h ↦ E_p[t]` 是 `(0,1)^16` 上的**双射**（数值证书：三个不同初值收敛到同一 `h*`；`Cov_p(t,t)` 最小特征值为正且随机方向上的 `logZ` 二阶方向导数为正；**非恒定**目标上的往返） | holds |
| `E3-H3` | 超出原 1e-5 容差的那两条**是二阶中心差分的 O(ε²) 截断**，**不是**重解失败（ε² 区间的对数-对数斜率为 2；每次扰动的 `h*` 重解都收敛且约束残差 ≤ 1e-12） | holds |

## 5. `baselines`

| 臂 | 身份 | 同源/异源 |
|---|---|---|
| `A1_0_1_field_fixed` | 固定 0/1 外场 `h_i = logit(π_0)` | 与生产的**换算口径**同源，**固定对象不同** |
| `A2_ising_field_fixed` | 固定 Ising 外场 `a_i = −η`（**生产口径**） | 与生产同源 |
| `C_centred` | 中心化 Autologistic | 同族，**不保证边际等于 π_0** |
| `D_exact_marginal_match` | 逐节点边际精确匹配（阻尼 Newton + 回溯线搜索） | 本轮核心 |
| `E_independent_BG` | `β = 0` 的独立 BG | 同族 |
| `BP_production_bp` | 生产 BP（`md_bp_ref` ≡ `tud_bp` ≡ `bp_core_field_local`）在 A2 模型上 | **与生产同源** |

**负控**：`E1-G5`（D 的场加 `1e-3` 偏置）、`E2-G4`（错误的换算因子）、`E3-G6`（`c_d/2`）、
`E4-G1-NEGCTL`（漏掉因子 N 的打分）、`E4-G8`（打乱标签）。**负控必须 FAIL；负控 PASS 即门失效。**

## 6. `controlled_variables`

- **固定**：网格（4×4 开边界四邻域，Q=16，24 边，12+12，度 {2:4,3:8,4:4}）、`π_0 = 0.1`、
  耦合扫描（生产刻度 `κ ∈ {0,0.05,0.10,0.15,0.20,0.30,0.45,0.60}`，0/1 刻度 `β_01 = 4κ`）、
  E4 的真值（`η=0.40, κ_ν=0.20, κ_τ=0.35`，**各向异性**）、样本量档位 `{1e3,1e4,1e5}`、每档重复数 200、
  BP 参数（`damping 0.1`、`maxit 30`、`tol 1e-6`）、数值精度（CSV `%.17g`）。
- **在变**：耦合（E1/E2）、控制分布 `q`（E3）、样本（E4）。
- **不许混用两套刻度**：两个刻度在每个表里**并列**给出（`parameters.csv` 与 `config_snapshot.yaml`）。

## 7. `parameters`

见 `parameters.csv`（71 行，每行带 `source`）与 `config_snapshot.yaml` 的 `parameters:` 段。
**所有数值只在这两处出现**，驱动代码不得另立常数。

## 8. `metrics`

先验层：逐节点边际（0/1）、按度分组的边际、`E[T_ν]`、`E[T_τ]`、两类方向的邻接联合概率与协方差、
先验熵、BP−精确边际差、`logZ`、条件数 `cond(C)`、Newton 迭代数与停止原因、
**原始打分 `‖∇ℓ‖∞`**、**均值单位残差 `max|m − q/N|`**、Newton 修正的 ∞ 范数、
最终 Jacobian 的条件数、非有限值计数、成功标志、种子。
**度量口径与方向在 `config_snapshot.yaml` 的 `sign_convention` / `fixed_quantities` 段冻结。**

## 9. `statistics`

- E1/E2/E3：**确定性**，无随机性（除 E3 的 `q=emp` 与 E2 的目标向量，各有**已声明的种子**）。
- E4：每个 `(变体, N, 重复)` 一次精确抽样（无 MCMC）；**1200 次主拟合**（3 档 N × 200 重复 × 2 变体），
  **12600 条参数记录**；**辅助拟合另计**（负控 100、初值无关性 6、梯度检查 6 = 112 行）。
- 统计量：偏差、`RMSE`、`SE`（解析，`(N·J)^{-1}` 的对角）、`|bias|/SE`、`RMSE/SE`；
  区间不适用（确定性或大样本），**不得把样本范围当区间**。
- 种子：**复现用旧轮实际消费的种子并标 `REPLAY_OF`**；新增随机工作（E2 的目标向量）单列并单独做交集核验。

## 10. `expected_output`

| 产物 | 数量 |
|---|---|
| `results/e1_*.csv` | 6（摘要、逐节点、场、交叉核对、BP、各向异性） |
| `results/e2_*.csv` | 4（场、往返、自由 π、**双射证书**） |
| `results/e3_*.csv` | 4（梯度、有限差分、负控、**逐扰动重解记录**） |
| `results/e4_*.csv` | 7（拟合、**逐拟合记录**、摘要、梯度检查、**非最优点检查**、**错误打分负控**、初值无关性、负控） |
| `results/learned_parameter_prior*.csv` | 2（V2 的逐行表与覆盖表） |
| `checks_original.txt` / `checks_diagnostic.txt` / `checks.txt` | 3 |
| `evidence/checks_python.txt` | 1（**独立 Python 实现的判决**） |
| `evidence/legacy_strict_verdict.txt` | 1（对旧轮的按原判据复判） |
| `report/*.md` | PROTOCOL_DEVIATIONS、V1_V8_CLOSEOUT、CLAIM_EVIDENCE.csv、REPORT_ZH、P2_DECISION |
| 图 | 4（边际随耦合、邻接相关性随耦合、Newton 收敛、解析 vs 数值梯度） |

## 11. `completion_criteria`（**可机检**）

**正确性（原判据，`checks_original.txt`）**
1. `E1-G1` D 的逐节点边际误差（8 个耦合点） `< 1e-8`；
2. `E1-G2` 枚举器与条带转移矩阵在 `logZ`、16 个边际、24 个相邻对上一致 `<= 1e-12`；
3. `E1-G3` 归一化 `< 1e-12`；`E1-G4` 非有限值 = 0 且 `cond(C) < 1e12`；
4. `E1-G5` 负控**必须 FAIL**；
5. `E2-G1` 往返 `< 1e-9`；`E2-G2` 完整联合分布复原 `<= 1e-12`；`E2-G4` 负控**必须 FAIL**；
6. `E3-G1` **每个** `(q,κ,方向,ε)` 的相对误差 `< 1e-5`；
7. `E3-G3` `‖λ‖∞ < 1e-10`；`E3-G4` `q=p` 时 `‖g‖∞ < 1e-9`；`E3-G6` 负控**必须 FAIL**；
8. `E4-G1` 解析梯度 vs **对数似然**的中心差分 `< 1e-5`；`E4-G2` **原始打分** `< 1e-8`；
9. `E4-G3` 小网格配分函数 `<= 1e-12`；`E4-G4` 初值无关 `< 1e-8`；`E4-G5` `|bias|/SE < 3`；
   `E4-G6` `RMSE/SE ∈ [0.9,1.2]`；`E4-G7` N=1e3 按 SE 标度；`E4-G8` 负控**必须 FAIL**；
10. `E2-H1`（双射）与 `E3-H3`（截断诊断）成立。

**资源（`checks_original.txt` 的 resource 类）**
11. `maxNumCompThreads` **实际**为 1（**设置后再查询**；设置器返回的是**旧值**）；
12. MATLAB **进程**峰值 working set `< 300 MB`。

**协议**
13. `checks_original.txt` 中**每一个**必需门 PASS（**辅助与诊断类不得抵消任何一个失败**）；
14. 交付表中 **FAILED 行数 = 0**；
15. `protocol/FROZEN_SHA256.csv` 与磁盘逐文件一致，且**身份**在正式执行前后不变；
16. `config_snapshot.yaml` 的 `config_hash` 用**项目的规范算法**封且可复现；
17. 独立 Python 判决（`evidence/checks_python.txt`）与 MATLAB 判决**一致**（同一原判据）。

**不满足即 `all_pass = false`；不得改门、不得换种子、不得删失败行。**

## 12. `risks`

| 风险 | 说明 | 处置 |
|---|---|---|
| 资源门与环境不相容 | 本机 MATLAB 空进程常驻可能已超 300 MB | 资源门**判 FAIL** 并如实说明；增量口径只作**诊断**，不得给原门判绿 |
| 单核预算 | 旧轮 493.657 s 是在 **6 线程** 下测的 | 必须**实测单核**；超 600 s 则停止消费预算并记录 |
| 原 E3 门在数学上不可达 | 二阶中心差分的 `O(ε²)` 截断在 `ε=1e-2` 达 1.5e-5 | 原门**判 FAIL**；修订写成 `PROPOSED` 草案，**不回溯** |
| 原 E4-G2 门非标度不变 | `‖∇ℓ‖∞ ∝ N` | 原门**判 FAIL**；修订写成 `PROPOSED` 草案 |
| 门崩溃而非报错 | 数据不全时检查会中止而不是报 FAIL | 已修：缺失组合记 `E3-TABLE-COMPLETE = FAIL` |
| MATLAB 陷阱 | 连续字符串（缺方括号）、`for x = cell` 迭代到**单元**、字符串内的 `'`、`maxNumCompThreads` 返回**旧值**、`invperm` 只接受矩阵 | 静态预检 `tools/md_matlab_syntax_check.py` + MATLAB 自己的 `checkcode` + 三方自检 |
| 身份分组错误 | 旧轮把 E1–E4 的驱动归入"不影响结果"组 | 本轮把四个驱动归入 **EST** |
| 跨轮 src 依赖 | 派生轮 import 别的轮次的 src | 本轮 `src/` 与 `tests/` **自包含**，上游只读并逐文件记 SHA |
| 与在办轮次争用 | 结果目录与种子区间 | 见 `impact_on_existing`；新种子区间单独核验 |

## 13. `impact_on_existing`

- **不修改** `EXP-20261127-MD-EXP001` 的任何文件（源码、结果、冻结清单、参数快照、验收记录、报告）。
- **不作废**旧轮的任何 claim：旧轮的判决**按原判据复判**并如实记 FAIL，写在
  `evidence/legacy_strict_verdict.txt` 与 `report/PROTOCOL_DEVIATIONS.md`；
  旧轮的**数值工作本身不受影响**（其 E1/E2 的门与 E4 的统计门仍然成立）。
- **不触碰** `项目迁移/**` 与 `01_algorithms/bgmrf_package/current_program_r2/**`。
- 与在办轮次**不争用**结果目录；新增的种子区间（261627002）单独登记并做交集核验。
- **不启动 MD-EXP-002**，不运行任何信道/NMSE 试验。

**附加必填**

- `dependencies`：`EXP-20261127-MD-EXP001`（只读证据）；`EXP-20261126-NTN-MRF-ATTRIB`（V2 的数据源，只读）；
  P0 审核报告；整改方案。
- `scope_limits`：4×4 先验层 + 归因轮的 17×20 生产图（V2 只做先验边际，不做估计）；
  **不外推**到任何信道族、任何 SNR、任何其他网格；**不产生**任何 NMSE 声明。
- `authorization`：`CONFIRM` —— 研究者指令原句："在 <WORKTREE> 执行 MD-EXP-001 的 P1 整改收口……
  照计划 R0→R5 执行。"（`confirmed_by`：研究者；2026-11-28）。
  计划要求"出现失败如实记录 FAIL 和 all_pass=false，不换种子、不删失败行"，
  "E3/E4 保留原判据；辅助诊断不能替代原门"，"主拟合1200次与参数记录12600行分开统计"。
