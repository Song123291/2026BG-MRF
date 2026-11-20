# current_program_r2 — GAMP 改版说明（R3，2026-10-09）

本版把**臂 1 由 UAMP 改为 GAMP**。框架未重建：`r2_entry` 唯一启动入口、一个主程序统一调度五算法、`case_builder_v1` 统一生成共享观测、统一统计/计时/绘图流程全部保留；臂 2-5 的公式、参数与调用**逐字节未动**。

## 唯一启动命令（不变）

```
cd <ROOT>
CURRENT_PROGRAM_RUNID=<new-id> matlab -batch "restoredefaultpath; run('current_program_r2/main/r2_entry.m')"
```

未指定 runID 时入口会用 `UAMP5-CURRENT-<时间戳>`。入口保护 P0-P7（含新增 P1b / P3b / P2 覆盖完整性）全过后才生成数据；输出目录已存在即拒写。

## 改了什么

| 类别 | 文件 | 改动 |
|---|---|---|
| 新增 | `algorithms/gmd_gamp_sbl/fun1_gmd_gamp_sbl_v2.m` | GMD-GAMP-SBL 包装器（统一签名 Y/A/sigma2/cfg；GMD 分解 → Φ≈G·F 核验 → 双模块 GAMP；含 Γ 稀疏先验精度更新） |
| 新增（逐字节复制） | `algorithms/gmd_gamp_sbl/gmd_decomp_v5361.m`、`gmd_two_module_v5361.m`、`validate_inputs.m` | 自 `algorithms_release/gmd_gamp_sbl/` 原样复制，SHA 登记在 L2 契约 |
| 新增 | `config/arm_identity_v2r1.m` | 五臂身份唯一来源：协议键 ↔ 当前键 ↔ 显示名 ↔ 引擎 ↔ 内外层预算 |
| 保留但退出调用链 | `algorithms/gmd_prior_uamp/fun1_gmdprior_uamp_v2.m` | 文件逐字节未动，不再被主程序调用 |
| 接线 | `main/main_v599_uamp5_v2.m` | 臂 1 句柄改 `@fun1_gmd_gamp_sbl_v2`；`arms` 改由身份表提供；新增路径；计时三分列；输出 `arm_budgets.csv` |
| 配置 | `config/uamp5_config_v1.m` | 新增臂 1 专用注册参数 `gmd_*`（TA/TB/tol/damping/a/b/c/d/fixed_*/tol_diag/max_sweeps/phi_recon_tol） |
| 统计 | `common/stats_v2r1.m` | 协议臂键 → 当前臂键映射（冻结协议资产只读，不改写） |
| 绘图 | `common/figs_fixednames_r1.m` | 身份取自身份表；**强制句重写**；输出文件名加 `r3_gamp` 后缀（刻意不与旧 GMD-UAMP 曲线同名） |
| 入口 | `main/r2_entry.m`、`guards/r2_preflight.m` | 新增路径与 L2 契约；P1b 引擎门、P2 覆盖完整性门、P3b 身份门 |
| 支撑 | `setup_current_program.m`、`tests/path_check.m`、`tests/smoke_deterministic.m` | 目录/符号清单同步；冒烟改测 GAMP 臂 |

## 算法身份（不得混称）

| # | 当前键 | 图例显示名 | 推断引擎 |
|---|---|---|---|
| 1 | `GMD_GAMP_SBL` | GMD-GAMP-SBL | **GAMP**（GMD 分解 + 双模块 GAMP） |
| 2 | `BG_MRF` | BG+MRF | UAMP（忠实实现） |
| 3 | `UAMP_PCPRIOR` | PC-SBL | UAMP（先验派生） |
| 4 | `UAMP_HBPRIOR` | HB-VBI | UAMP（先验派生） |
| 5 | `UAMP_NIGPRIOR` | E-SBL | UAMP（先验派生） |

冻结协议 `assets/protocol_v2.mat` 的 `pr.arms` 仍记录历史键 `UAMP_GMDPRIOR`（该资产只读、不得改写）；二者由 `config/arm_identity_v2r1.m` 的注册映射连接，由 `r2_preflight` P3b 双向强制。

## 计时口径

`persample_v2.csv` 新增两列：`cost_prep_s`（预处理/分解耗时）与 `cost_iter_s`（迭代求解耗时），`cost_s` 为端到端。**只有臂 1 单独埋点了分解耗时**（真实执行、不做缓存）；臂 2-5 是单一求解循环，`cost_iter_s = cost_s`，其 `cost_prep_s` 记为 `NaN`（未单独埋点，不是 0）。

各臂内外层预算见每次运行输出的 `arm_budgets.csv` 与 L2 契约 `BUDGET_GMD` 行。**外层次数相同不等于计算量相同**：臂 1 每外层迭代内含 TA=10 + TB=10 次内层更新，臂 3/4/5 每外层仅一次扫描，臂 2 内含 BP（maxit=30）。

## 契约分层（P2）

- L0 `results/CODE_RUNTIME_R2/runtime_contract.csv` — 冻结 v1 基线
- L1 `results/CODE_RUNTIME_R2/runtime_contract_r2sha.csv` — r2 入口层追加件
- **L2 `results/CODE_RUNTIME_R2/runtime_contract_gmdgamp_v1.csv` — 本版追加件（必需）**：删除该文件将导致 P2 拒绝运行，不得静默降级

P2 另加**覆盖完整性门**：包内每一个 `.m` 文件都必须被某一层契约覆盖，否则拒绝。

## 不变的边界

不改种子、不调参、不增样本、不换其余四臂算法版本、不使用 CONFIRM 段（信道段 1022001:1022300、噪声基 4280000000 本版零调用）。本版**只做小规模验证**，未启动完整批量实验。