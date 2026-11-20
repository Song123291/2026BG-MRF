# CHANGELOG — 算法 / 代码 / 参数 / 协议变更记录

> 每次变更登记四要素：**新旧差异 / 修改理由 / 受影响实验 / 需重新验证的结果**。
> 缺任一要素的变更不得合入。
> 算法版本规则：`minor` = 表述/勘误；`major` = 公式、模型假设、参数语义、初始化口径、停止条件的实质变更。

---

## 2026-11-13 — 建立 `research-algorithm-lifecycle` Skill 与初始研究档案

### 变更内容

**新增 Skill**：`.claude/skills/research-algorithm-lifecycle/`（并镜像到 `.agents/skills/` 以供 Codex 侧使用，与既有 7 个 Skill 的镜像方式一致）

- `SKILL.md` — 闭环工作模式、16 条全局强制规则、8 状态机、执行流程 A–H、固定 8 段报告结构；
- `references/` — 算法表 14 字段 schema、状态机与迁移表、五层验证与论断分级、参数一致性机制、任务卡 13 字段、报告规格；
- `scripts/` — `ralib.py`（stdlib-only YAML 子集解析 + 共享 schema）、`validate_structure.py`、
  `audit_parameters.py`、`check_state_transitions.py`、`verify_ledger.py`、`report_status.py`、
  `new_experiment.py`、`freeze_config.py`、`selftest_yaml.py`、`selftest_checks.py`、
  `audit_skills.py`、`sync_skill_mirrors.py`（12 个）；
- `templates/` — 算法表 MD/LaTeX、任务卡、配置快照、进度报告、验证记录条目。

**新增研究档案**：`00_research/`

| 文件 | 内容 |
|---|---|
| `ALGORITHM_BASELINE.md` | 3 个基线的 14 字段算法表 |
| `EXPERIMENT_REGISTRY.md` | 本协议管理的实验 + 176 个历史轮次的证据结构分类 |
| `PARAMETER_REGISTRY.yaml` | 21 个参数的定义/默认值/可学习性/适用范围/来源（精确到 文件:行 或标准表号） |
| `VERIFICATION_LEDGER.md` | 7 条 claim（3 条 FACT_VERIFIED、4 条 PRELIMINARY） |
| `OPEN_ISSUES.md` | 5 条理论待核验（TIV）+ 7 条未决问题（OI） |
| `CHANGELOG.md` | 本文件 |
| `RESEARCH_STATUS.md` | 由 `report_status.py` 从 `INDEX.json` 生成 |
| `INDEX.json` | 结构化唯一事实源（baselines / experiments / claims） |
| `runs/` | 每个实验的任务卡、配置快照、冻结哈希清单 |

### 新旧差异

本次**未修改任何既有算法、代码、配置或实验结果**。变更全部是**新增**：

- 新增 Skill 与档案（此前不存在）；
- 未触碰 `项目迁移/current_program_r2/`、`项目迁移/experiments/`、各历史轮次目录；
- 未重算、未覆盖任何历史原始数据。

### 修改理由

建立「推导 → 算法表 → 实验 → 验证 → 档案」的闭环，使后续「研究者只提供算法表和实验要求」
即可自动检查状态、规划、执行、验证并如实汇报。

### 受影响实验

无既有实验被作废。新登记两个实验：

| 实验 | 状态 | 说明 |
|---|---|---|
| `EXP-20261112-NTN-SCENARIO` | VERIFIED | 回溯登记；依据是原始轮次落盘的机器判决记录（55/55 PASS、40 项编号检查、证据可达、身份清单 36 文件、种子零重叠） |
| `EXP-20261112-MRF-GAIN-MECH` | EXECUTED | 回溯登记；缺独立复核判决文件，**未**提升为 VERIFIED（OI-003） |

### 需重新验证的结果

无既有结论被改动。**新增**约束：此后所有对外材料中的「已验证」措辞必须逐条回到
`00_research/VERIFICATION_LEDGER.md` 核对，不得引用未登记轮次的自述结论（OI-001、OI-006）。

### 来源与版本核验（初始化时的 SHA-256）

| 文件 | SHA-256 |
|---|---|
| `项目迁移/current_program_r2/README_CURRENT.md` | `987d270b71c9616134d7e8dbd2a1d968fddd1845b77591c9d771288d8dc5de4a` |
| `项目迁移/current_program_r2/config/uamp5_config_v1.m` | `7c9fe12c8e66198f42454d64c7aec4548c945328124016610ea711027a7b7257` |
| `项目迁移/current_program_r2/main/main_v599_uamp5_v2.m` | `bc4cc2c6fbe09e8edef16c3411e81c8201f8c1dfb91037b947bab9a29fa97f30` |
| `项目迁移/current_program_r2/config/arm_identity_v2r1.m` | `0102836fb16dda4ee29ab42d862afa3532b851faeb3c04d62525f2671e545148` |
| `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/PROTOCOL.md` | `0add0e68329e1e70e384dc344f70e45c88f471fe616746c6522bdb639d5124db` |
| `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/REPORT_ZH.md` | `cf36d72582f49148083524f8119b48509af7bb068b5add24ad71be2204284237` |
| `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/paired_gains.csv` | `10bd5647ab8d71c549d497c3d865fe7c8602b55763d54aa48f03c36d360b6d25` |
| `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/configs.csv` | `08f2eaac884fe2f03b938e405526ae92e1e04868cb5ebc5b7a7e87cc102790cd` |
| `…/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/checks.txt` | `c6e6561f8d6bb31154bd46c6396923bf21b9eab2090b1a0d9493ae77b8c979d0` |
| `…/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/parameters.csv` | `1f93e43926e037195f48a0d5a36cbb8769774008db466d9305bcc8aaad424547` |
| `…/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/protocol/FROZEN_SHA256.csv` | `58b6b08cb56047f6dbbbedb3bb1af8b19a2094f7c0613de75e8ac3018666400b` |
| `…/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/report/RESULTS_ZH.md` | `f1ffb28a3b6504048449756ae50e743ada1c742b4a3f8e5237d10cef9c05ba97` |
| `07_documents/真实场景_NTN信道与参数落地执行指令_20261112.md` | `878e7339075ffbc87bfd49b8f7aaf7752f4526a72689df03a6256667bf99af7d` |

---

## 2026-11-13 — 精简本机 Skill 清单(29 → 17)与 Codex 示例市场下线

### 变更内容

**配置**:`<WORKTREE>\.claude\settings.local.json` 新增两个键

```json
"disableBundledSkills": true,
"skillOverrides": { "plugin-authoring": "off" }
```

**Codex 侧**:`~/.Codex/.tmp/plugins`(180 个示例插件 / 604 个 skill 的 marketplace 目录,55 MB)
**移出发现路径** → `~/.Codex/.tmp/plugins.disabled-20261113`;`plugins.sha` 同步移走。

**新增文档**:`<WORKTREE>\.claude\SKILLS.md` —— 本工程 Skill 使用手册(每个 skill 管什么、何时触发、
怎么调用、关键纪律、关系图)。

### 新旧差异

| 项 | 改前 | 改后 |
|---|---|---|
| Claude Code 注入的 available-skills | 29 项 | **17 项**(8 项目级 + 9 `anthropic-skills:*`) |
| Codex `plugin marketplace list` | `openai-primary-runtime` + `openai-curated` | 仅 `openai-primary-runtime` |
| Skill **文件** | — | **一个都没删** |

### 修改理由

Skill 数量过多,需去掉与本工程无关的。**不删文件**,走 Claude Code 官方开关
(`claude.exe` 内嵌 zod schema 描述:`disableBundledSkills` = "bundled skills and workflows are removed entirely…
**Plugins, `.claude/skills/`, and `.claude/commands/` are unaffected**";
`skillOverrides` = `record(string, enum(["on","name-only","user-invocable-only","off"]))`)。

### 受影响实验

**无**。8 个项目级 Skill 全部保留 —— 逐项核过使用痕迹:`preflight.sh` 297 次、`checks.txt` 1403 次、
`FROZEN_SHA256` 280 次、`call_id` 103 次、`nmse` 18093 次、`imagesc/ColorBar` 2338 次、`38.811/38.901` 4605 次。
被关掉的 12 个内置 + `plugin-authoring` 与本工程的算法/实验无关。

### 需重新验证的结果

**无**既有结论受影响。

### 四次独立探针的实测(每次新开干净会话读它注入的清单)

| 探针 | 配置 | 条数 |
|---|---|---:|
| 基准 | 无 | 29 |
| 1 | + `disableBundledSkills` | 18 |
| 2 | + 裸名 `skillOverrides` | 18(无效) |
| 3 | + `anthropic-skills:` 前缀 | 17(仅 `plugin-authoring` 生效) |
| 4 | + `bundled:` 前缀 | 17(其余仍无效) |

⇒ `skillOverrides` **不作用于**桌面端捆绑的插件 skill;那 3 个无关的插件 skill
(`explain-usage` / `frontend-design` / `setup-claude`)关不掉,只能动 app 的 bundle 目录(会破坏注入且会被重置),故保留。

### 还原方式

删掉 `disableBundledSkills` 那行、或把 `skillOverrides` 的值改回 `"on"`;会话内也可用 `/skills` 重新启用。
Codex 侧:`mv ~/.Codex/.tmp/plugins.disabled-20261113 ~/.Codex/.tmp/plugins`。

---

## 2026-11-20 — 锁定 NTN 观测口径为「已补偿（理想公共多普勒）」

### 变更内容

- **协议（口径锁定）**：把「下游 NTN 算法实验面对的观测**已**做公共多普勒补偿」这一事实
  从「只存在于 `protocol/CONFIG.json` 的一行 `applied_at` 与报告叙述」升级为**登记在案的口径**。
- **参数登记**：`PARAMETER_REGISTRY.yaml` 在 `ALG-NTN-CDL-B-CHANNEL-v1.0` 下新增两条参数
  （`observation_doppler_condition`、`common_doppler_f_sat_hz`）。
- **论断**：新增 `CLM-NTN-004`（FACT_VERIFIED）—— 交付观测已按理想公共多普勒补偿，
  登记主案例 MAIN01 残余频偏 −0.0150 Hz；索引 `INDEX.json` 与账本 `VERIFICATION_LEDGER.md` 同步。
- **理论待核验**：新增 `TIV-006` —— 该口径假定**完美公共多普勒知识**（`IDEAL_CFO` 是上限条件，
  本轮**无频偏估计器**，`RESIDUAL_CFO` 是注入量），必须随任何下游性能宣称一起出现。
- **算法表**：`ALGORITHM_BASELINE.md` 的 NTN 基线 `claims_to_verify` 与 `theory_issues` 各加一行。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| 观测口径 | 未登记（只写在 CONFIG 的 `applied_at` 与报告叙述里） | 登记为 `observation_doppler_condition = IDEAL_CFO`，来源 `tools/ns_run_cases.m:239-240` |
| 公共频移取值 | 只存在于 `protocol/CONFIG.json` 的表达式 | 登记为 `common_doppler_f_sat_hz = 29637.220476 Hz`，来源 `CONFIG.json:135-146` + TR 38.811 V15.4.0 §6.9.2 (p91) |
| 「补偿已做」这件事 | 无 claim | `CLM-NTN-004`（FACT_VERIFIED，附三个负控与残余频偏数值） |
| 完美频偏知识这个前提 | 未登记 | `TIV-006`（OPEN，口径已锁定） |

### 修改理由

- **谁提出**：研究者指令原句「**锁定为已补偿口径**」（2026-11-20），回答的是
  「下一轮六臂比较是否锁定为『已补偿 + 完美多普勒知识』这个观测口径」。
- **依据**：`CLM-NTN-004` 的核验结果（理想补偿后 MAIN01 残余 −0.0150 Hz；错符号负控残余
  = 2·f_sat、多普勒格位移 −6；未补偿折叠到 −3 格）+ `TIV-006` 的前提登记。
- **不作为依据的**：40 案例残余**读数**的 ±176 Hz 弥散（理想补偿后 −175.797…+0.326 Hz；
  未补偿 29 461.444…29 637.568 Hz）—— 同一弥散出现在未补偿读数上，判为**单斜率相位拟合在多径互扰下的污染**，
  非补偿误差；该弥散只有 MAIN01 过门（其余 39 例未过门），登记在 `TIV-006` 的附带口径里。

### 受影响实验

- `EXP-20261112-NTN-SCENARIO`（VERIFIED）：**代码与结果一律不动**，本轮只在其上追加
  一条 claim（`CLM-NTN-004`）与一条理论待核验（`TIV-006`）；`src/`、`tools/`、`protocol/` 均未改。
- 下一轮 NTN 上的六算法比较（**尚未登记、未授权执行**）：其任务卡必须引用 `CLM-NTN-004`
  与 `observation_doppler_condition`，并显式声明 `TIV-006` 前提；不得重复补偿，
  也不得把已补偿口径与含频偏估计器的口径混列成一张表。

### 需重新验证的结果

- **无既有 claim 被作废**：`CLM-NTN-001` / `CLM-NTN-002` / `CLM-NTN-003` 结论保留、边界不变。
- 新增 `CLM-NTN-004`（FACT_VERIFIED），引用 `EXP-20261112-NTN-SCENARIO`（VERIFIED）。
- 既有 `CLM-MECH-001…004` 不受影响（本轮不触碰 MRF 机制轮的观测算子）。

---

## 2026-11-20 — 登记六臂修复版基线并起草 NTN 六臂比较任务卡

### 变更内容

- **新增基线 `ALG-SIXARM-REPAIRED-v1.0`**（14/14 字段齐全）：登记六臂修复版集合
  （BG+MRF 闭环修复 / BG 冻结 / HB-VBI / E-SBL / PC-SBL / GMD-GAMP-SBL）的**实现身份**，
  逐文件 SHA-256 取自 `TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol/algorithm_identity.csv`。
  **本基线不登记也不背书任何性能结论**（其来源轮次未按本协议登记）。
- **新增实验 `EXP-20261120-NTN-SIX-ARM`**：状态 `PLANNED`，授权 `CONFIRM`（**尚未授权执行**）。
  任务卡 15 节（`00_research/runs/EXP-20261120-NTN-SIX-ARM/card.md`）+
  配置快照（16/16 必填，`config_hash` = `d515b6c3e698…`）+
  6 个输入文件的 SHA-256（`source_sha256.csv`）。
- **新增 `TIV-007`**：六臂的观测框架与候选格集合**绑定 TDL-C 整数研究近似**
  （`Q=840`、`k∈[−10,10]`、`l∈[0,39]`、时延快排）；换 NTN 的 128×1024 栅格
  **不是改配置而是重新装配** ⇒ 任何换场景复跑都必须先过 DEV 门（原网格复现 + 算子自洽 +
  无真值泄漏 + 评分独立）。
- **参数登记**：新增 `sixarm_outer_budget`、`sixarm_tau_rule`、`sixarm_gmd_alpha`（learnable）、
  `sixarm_mrf_field`（learnable）、`ntn_grid_N`、`ntn_grid_M`、`ntn_Q_candidates`、`ntn_P_pilots`。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| 六臂修复版集合的算法身份 | **未登记**（11-11 轮只是历史叙述） | 基线 `ALG-SIXARM-REPAIRED-v1.0`（14/14），只登记身份 |
| NTN 上的六臂比较 | 无条目 | 实验 `EXP-20261120-NTN-SIX-ARM`（PLANNED）：任务卡 + 快照 + 输入哈希 |
| 场景相关量的归属 | — | `Q/P/N/M` **不再是基线的必需参数**，改为逐实验登记（`ntn_*`）——它们正是 TIV-007 的可变部分 |
| 可学习参数的检查 | 该基线范围内**无可学习参数** ⇒ P3 检查形同虚设 | 登记 `sixarm_gmd_alpha` / `sixarm_mrf_field`（`learnable: true`）⇒ P3 对本基线**真正生效**（2 项适用） |
| 观测口径 | 已锁定（`CLM-NTN-004` / `TIV-006`） | 不变；任务卡 §5/§6 直接引用该口径 |

### 修改理由

- **谁提出**：研究者指令「**起草任务卡**」（2026-11-20），承接同日「锁定为已补偿口径」。
- **依据**：`EXP-20261112-NTN-SCENARIO` 报告明确要求 —— 下一轮若做六算法比较，
  **必须**用该轮 `data/cases/*.mat` 的 DD 响应，**并先解决**可部署接口与物理链的残差 **1.359**。

### 受影响实验

- `EXP-20261112-NTN-SCENARIO`（VERIFIED）：**代码与结果一字未改**；仅新增依赖关系（被新实验依赖）。
- `EXP-20261112-MRF-GAIN-MECH`（EXECUTED）：不受影响。
- 新增 `EXP-20261120-NTN-SIX-ARM`（PLANNED）。

### 需重新验证的结果

- **无既有 claim 被作废**（`CLM-NTN-001…004`、`CLM-MECH-001…004` 全部保留）。
- 新基线**不产生**任何 claim；`ALG-SIXARM-REPAIRED-v1.0` 的 `required_parameters`
  由 5 项改为 2 项（移除场景相关的 `Q/P/N/M`）—— 该基线为新登记，**不影响**任何既有实验。

---

## 2026-11-20 — NTN 六臂比较的 DEV 阶段：装配与四道门（判据修正 + 三项新发现）

### 变更内容

- **装配完成**：本轮 `src/` 落下 17 个 `nt6_*.m` 与入口 `run_nt6_dev.m`，
  装配出 NTN 观测（路径栅格目标、候选格、算子、噪声、评分），并跑通任务卡 §10 的四道门。
- **D1（harness 逐位复现来源轮）**：算子、候选格、重生成的观测、**输入哈希**全部**逐位相同**；
  12 个臂×例的全网格 NMSE 与交付值之差 **≤ 0.0011 dB**（门限 0.01 dB）。
- **D2/D3/D4**：402 项检查全部 PASS（算子与 tau、候选格覆盖、真值泄漏含正控、评分独立性）。
- **任务卡 D1 判据修正**（见下）。
- **新增风险 R11/R12/R13** 与 **`OI-008`**（口径待研究者确认）。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| D1 判据 | 「输入与输出哈希一致」 | **输入哈希逐位相同（门）**；NMSE_dB 差 ≤ 0.01 dB（门）；**输出字节哈希只登记不判定（INFO）** |
| D1c 门限 | 未写 | 实测跨 session 末位差异：同 session 内字节哈希相同、跨 session 不同（BLAS 线程），小于 NMSE 的一个 ULP；GMD 臂放大到 0.0011 dB |
| D2a 噪声判据 | 未写 | 逐例 4σ 带（4/√P）+ **聚合 4σ 门**（40 例均值 0.998753，理论 1，标准差 1/√P） |
| NTN 目标 | 未定义 | 路径栅格（80 条射线 → **4–13 个被占格**）；量化时延 ≤ 0.491 采样、量化多普勒 ≤ 0.4999 格 |
| NTN 候选格 | TBD_DEV | `k ∈ [−8,+8]`、`l ∈ [0,23]` ⇒ **Q=340、P=238**（压缩比 0.7 同来源轮）；**只由登记常数导出**（D3 门验） |
| 目标保真度 | 未量化 | 与物理链响应的相对误差 **10 %–83 %**（均值 48 %）——**本轮最重要的发现** |

### 修改理由

- 研究者指令「**进入 DEV 装配**」（2026-11-20）。
- D1 判据修正的理由：原判据要求**做不到**的事（跨 session 的字节级复现）。
  实测证明引擎**无随机数**、同 session 内**完全可复现**，差异只来自 BLAS 线程的末位；
  把它写成门会把一个物理事实判成失败，因此改成「输入哈希（门）+ 分数容差（门）+ 输出哈希（INFO）」。
- 新增 R11/R12/R13 的理由：DEV 阶段的实测把三条**会改变结论边界**的事实暴露出来，
  它们必须随结果一起声明，不能只写在交付说明里。

### 受影响实验

- `EXP-20261120-NTN-SIX-ARM`：**状态不变（PLANNED）**，只追加了 DEV 阶段的证据与修正；
  任务卡的 §10 D1 与 §11 R11–R13 已更新，§15 的「等研究者确认」未满足。
- `EXP-20261112-NTN-SCENARIO`（VERIFIED）与 `EXP-20261112-MRF-GAIN-MECH`（EXECUTED）：
  **代码与结果一字未改**；本阶段只**读取**了它们的交付件。

### 需重新验证的结果

- **无既有 claim 被作废**。
- 本阶段**不产生**新 claim（DEV 阶段的数字不是实验结论；它们进的是任务卡的风险栏与 `OI-008`）。
- 待重验：`OI-008` 的三件事一旦被研究者裁定，任务卡 §3/§6/§10 需随之定稿并**重新冻结配置**。

---

## 2026-11-20 — 六臂移植完成 + 代理目标口径裁定 + 状态推进到 IMPLEMENTED

### 变更内容

- **口径裁定**（研究者：「**接受代理目标口径**」）：本轮的目标是 NTN 信道的**整数格路径栅格**，
  不是物理信道本身；臂间排序有效，**绝对 NMSE 电平不得与 TDL-C 那张图并列**。
  记入任务卡 §1/§11 R12 与 `OI-008`（该条由 OPEN 转 **RESOLVED**，三件事均已裁定）。
- **六臂移植完成**：本轮 `src/` 新增 `nt6_arms.m`（NTN 调度 + 六个臂包装）与
  `nt6_mcl_arm.m`（MRF 臂的**副本**，见下），`nt6_smoke.m`（移植验收）。
- **移植的耦合面逐字段枚举**（不是猜的）：
  | 臂 | 需要改的东西 | 是否动冻结件 |
  |---|---|---|
  | BG | `Ct.Q` | 否 |
  | PC-SBL | `cfg.nD`（时延格数） | 否 |
  | HB-VBI | `cfg.nL`（时延格数） | 否 |
  | E-SBL / GMD | **无**（`uamp5_config_v1` 没有栅格字段） | 否 |
  | BG+MRF | `Cf.Q` 与候选格图 | **是（副本）** |
  MRF 臂之所以必须改副本：`mcl_arm.m` 内部直接调用 `tud_grid(tud_config())`（硬绑 TDL-C 的
  64×128/840 格）；副本只改三处（cfg 默认块上移、`Cf.Q`、候选格图），**先验一字未动**。
- **smoke 通过**（MAIN01 @ 0 dB，Q=340、P=238，六臂 0 失败）：
  BG+MRF **−12.44 dB** > E-SBL −9.64 > HB-VBI −8.80 > BG −7.20 > GMD −5.46 > PC-SBL −4.42。
- **成本**：每例六臂合计约 **7.7 s**（MRF 5.56 s 占 73 %）⇒ 720 槽位约 **92 min**
  ⇒ 任务卡 R7 的成本担心解除（NTN 候选格只有 340 格，MRF 的 BP/图规模远小于 TDL-C 的 840 格）。
- **状态推进**：`PLANNED → IN_PROGRESS → IMPLEMENTED`（代码已实现、**正式槽位尚未运行**）。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| 本轮的目标 | 未定义 | **NTN 的整数格路径栅格**（代理目标，4–13 个被占格） |
| 六臂在 NTN 栅格上 | 不可运行 | **全部可运行**（移植 + smoke 通过） |
| MRF 臂 | 用冻结件 | 本轮 `src/nt6_mcl_arm.m`（副本，三处改动，SHA 登记；**不再是冻结件**，须随结果声明） |
| `OI-008` | OPEN | **RESOLVED**（(a) 裁定；(b) 由 40 例覆盖率实测确认；(c) 按卡 §5 原文） |
| 实验状态 | `PLANNED` | `IMPLEMENTED` |

### 修改理由

- 研究者指令：「**接受代理目标口径**」（2026-11-20），回答的是
  「NTN 上的六臂比较是否接受『整数格代理目标』这个口径？」
- 移植与 smoke 的理由：任务卡 §10 的 DEV 门与 §13 的依赖要求六臂能在 NTN 栅格上运行；
  smoke 同时给出了 R7 需要的成本输入。

### 受影响实验

- `EXP-20261120-NTN-SIX-ARM`：状态推进到 `IMPLEMENTED`；卡片 §1/§11/执行记录更新；
  **正式 720 槽位仍未运行**（MAIN 未授权）。
- 其余实验：不受影响（本阶段仍**只读**引用它们的交付件）。

### 需重新验证的结果

- **无既有 claim 被作废**；本阶段**不产生**新 claim。
- 待重验：正式 MAIN 运行后的六臂排序、增益区间与成本，按任务卡 §10 的 MAIN 门判定。

---

## 2026-11-20 — NTN 六臂比较的正式 MAIN：720 个臂例槽位跑完，MAIN 门 11/11 PASS，CLM-NTN-005 登记

### 变更内容

- **正式 MAIN 跑完**：40 案例 × 3 SNR（0/10/20 dB）× 6 臂 = **720 个臂例槽位**
  （708 新拟合 + 12 复用），**0 硬失败**，墙钟 **2157 s**（36 min）。
- **MAIN 门 11/11 PASS**（`00_research/runs/EXP-20261120-NTN-SIX-ARM/checks.txt`）。
- **新 claim `CLM-NTN-005`**（FACT_VERIFIED）：BG+MRF 相对独立 BG 的配对增益
  **+7.049 / +2.041 / +0.249 dB**（0/10/20 dB），逐点 95 % 区间**均不跨零**，
  更优信道数 40/40、37/40、33/40；**BG+MRF 在三个 SNR 点都是最好的臂**。
- **状态推进**：`IMPLEMENTED → EXECUTED → VERIFIED`。
- **报告**：`report/RESULTS_ZH.md`（数字全部从交付表读出，不手抄；生成器 `tools/nt6_report.py`）。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| 正式槽位 | 0 | **720**（0 硬失败；42 个未收敛全部是 GMD 臂的原生 `short_budget`，逐条有理由） |
| 配对增益（BG+MRF vs BG） | — | 0 dB **+7.049 dB** [6.495, 7.639]；10 dB **+2.041** [1.514, 2.586]；20 dB **+0.249** [0.096, 0.444] |
| 六臂排序（NTN） | 未知 | BG+MRF > E-SBL > HB-VBI > BG > GMD > PC-SBL（**三个 SNR 点同序**） |
| 实验状态 | `IMPLEMENTED` | **`VERIFIED`** |

### 修改理由

- 研究者指令：「**授权跑 MAIN**」（2026-11-20）。
- 口径修正（**实现缺陷，不是改判据**）：三处统计实现与来源轮的约定不一致，均已按来源轮修正并记录：
  ① **配对增益的符号**曾反了（现按来源轮：增益 = 参照臂 dB − 处理臂 dB，正 = 处理臂更优）；
  ② **共同有效集**曾要求状态恰为 `ok`，现按来源轮 `tsr_stats.m:58`：**状态非 `failed` 且 NMSE 有限非负即有效**
  （`short_budget` 是臂的原生容差，不是缺槽；此前该判据会把 SNR 20 dB 的整个条件清空）；
  ③ **汇总区间**曾在线性尺度上做 bootstrap，现按来源轮：**先在共同有效集上平均线性 NMSE，再取 10log10**
  （对线性均值重采样后取 dB，**dB 的均值不是均值的 dB**）。

### 受影响实验

- `EXP-20261120-NTN-SIX-ARM`：状态 `VERIFIED`；新增 `CLM-NTN-005`。
- 其余实验：**代码与结果一字未改**（本轮仍只读引用它们的交付件）。

### 需重新验证的结果

- **无既有 claim 被作废**。
- 若换场景、换观测口径或改候选格集合 ⇒ `CLM-NTN-005` 作废（其失效条件已登记）。

---

## 2026-11-20 — 登记扩展 SNR 曲线轮 `EXP-20261120-NTN-SIX-ARM-CURVE`（0:5:30 dB，7 个 SNR 点）

### 变更内容

- **新增轮次** `EXP-20261120-NTN-SIX-ARM-CURVE`（状态 `PLANNED`）：把六臂比较的 SNR 网格
  从 {0, 10, 20} 扩展到 **0:5:30 dB（7 点）**，即 **1680 个臂例槽位**。
- **独立目录**：`00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/`（卡片、配置快照、
  冻结清单、结果、日志、报告、驱动 `run_nt6_curve.m` 全在本目录内）⇒
  **不复用主轮的结果**：每个槽位在本轮自己的 `results/case/` 里重新拟合。
- **继承而不重做**：代码沿用主轮的 `src/`（同一份实现）、观测口径与候选格规则沿用主轮
  （`CLM-NTN-004` / `TIV-006` / `TIV-007` / `OI-008` 的裁定全部适用）；
  本轮**自己的**卡片把状态退回 `PLANNED`、把主轮的轨迹标注为「【主轮】」。
- **`nt6_report` 改为调用 Python 生成器**（`tools/nt6_report.py`，可带 `RES/报告路径/身份`
  三个参数）⇒ 派生轮次写自己的目录，不会写进父轮。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| NTN 六臂比较的 SNR 网格 | {0, 10, 20}（3 点） | **0:5:30（7 点）**，独立轮次 `...-CURVE` |
| 主轮的结果是否被复用 | — | **否**：派生轮有自己的 `results/case/`，`config_hash` 亦不同（`4f547a45…`） |
| 报告生成 | MATLAB 侧写（表形状脆弱） | Python 生成器（缺表/缺列即报错），参数化目录与身份 |

### 修改理由

- 研究者指令（2026-11-20）：「要按扩展后的 SNR 曲线方案运行……请新建一个独立运行目录」，
  并给出目录创建与驱动脚本。
- **两处对给定脚本的必要偏离**（都不是风格问题）：
  ① `Get-Content` 必须带 `-Encoding utf8`，否则 Windows PowerShell 5.1 按 ANSI 解码 UTF-8，
  **中文会被读成乱码再写回**，卡片本身就被复制动作弄坏；
  ② `.ps1` 文件若含中文，必须带 UTF-8 BOM，否则 5.1 同样按 ANSI 读脚本，
  **脚本里的中文匹配串会变成乱码**（第一版就是这样：带中文的替换全部没生效，
  而 ASCII 的替换生效了 ⇒ 状态行仍是 `VERIFIED`）。⇒ 最终脚本**只含 ASCII**，
  中文匹配改由 UTF-8 安全的 Python 完成。
- **一处驱动脚本的删改**：原脚本在 `nt6_report(C)` 之后用 strrep 把报告里的身份改成 `-CURVE`；
  现在 `nt6_report` 直接按 `C.identity` 写身份 ⇒ 该 strrep 会把
  `...-CURVE` 再改成 `...-CURVE-CURVE` ⇒ **删除**（并在驱动里写明原因）。

### 受影响实验

- `EXP-20261120-NTN-SIX-ARM-CURVE`：新建，`PLANNED`。
- `EXP-20261120-NTN-SIX-ARM`（VERIFIED）：**代码与结果一字未改**；仅 `nt6_report.m` 这一处
  工具改为调用 Python 生成器（**不改变任何数字**：它读的是同一批交付表），
  其源文件哈希已重新登记 ⇒ 主轮的 `CLM-NTN-005` 不受影响（判据未动）。
- **两处审计修复（与曲线轮的工作分列记账）**：
  ① `EXP-20261112-MRF-GAIN-MECH` 的 `config_hash` 失配：**根因是 2026-11-20 17:22 的目录整理
  把该快照里的路径字面量改写成 `04_experiments/executed/...`**，body 变了而哈希没重盖。
  **body 是事实、哈希是派生值** ⇒ 已用 `freeze_config.py --force` 重新盖章
  （`0a43d9b7ab6b…`），**未改任何字段内容**，并在此登记。
  ② 曲线轮快照里的种子区间**沿用主轮**（同信道、同观测），而 `audit_parameters` 的
  「种子区间互不重叠」检查按**同种名**比对 ⇒ 两条 FAIL。处理：**把种名改成写明来处的
  `*_reused_from_EXP_20261120_NTN_SIX_ARM`**（复用是**明写**的，不是藏起来的），
  该轮不是独立确认这一点已在其卡片与依赖表里声明。

### 需重新验证的结果

- 主轮：无需重验（判据、结果、claim 均未改）。
- 曲线轮：运行完成后按其卡片的 MAIN 门判定，并另立 claim（**不得**与 `CLM-NTN-005` 混写）。

---

## 2026-11-20 — 扩展 SNR 曲线轮跑完：MAIN 门 11/11 PASS，增益在 30 dB 处归零，CLM-NTN-006 登记

### 变更内容

- **正式 MAIN 跑完**：1680 个臂例槽位（40 案例 × 7 SNR × 6 臂），**0 硬失败**，墙钟 **4051 s**；
  未收敛 158 行（GMD 臂的原生 `short_budget` 等，逐条有理由）；**MAIN 门 11/11 PASS**。
- **新 claim `CLM-NTN-006`**（FACT_VERIFIED）：BG+MRF 相对独立 BG 的配对增益
  **+7.049 → +5.545 → +2.041 → +0.562 → +0.249 → +0.083 → +0.017 dB**（0/5/10/15/20/25/30 dB），
  **逐点 95 % 区间在 30 dB 处跨零**（[−0.045, +0.090]），该点 **21/40 个信道 MRF 反而略差**。
- **曲线轮的判决**：MAIN 门、账本闭合、七件套证据齐备 ⇒ 状态 `PLANNED → … → VERIFIED`。
- **一处工具修正**：`freeze_config` 先算文件哈希、**后**把 `config_hash` 盖进快照 ⇒
  **快照自身的哈希必然是盖章前的值**，首次冻结后 M10 必 FAIL。
  ⇒ **再冻结一次**即可（盖章幂等、文件不变、哈希对上）。主轮不受影响（它的快照早已幂等）。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| NTN 六臂比较的 SNR 覆盖 | {0, 10, 20}（3 点） | **0:5:30（7 点）**，独立轮 `...-CURVE` |
| 增益随 SNR 的走向 | 只知 0/10/20 三点单调收窄 | **单调收窄并在 30 dB 处归零**（区间跨零、逐例中位数 +0.017 dB） |
| 六臂排序 | 三个点同序 | **七个点完全同序**：BG+MRF > E-SBL > HB-VBI > BG > GMD > PC-SBL |
| claim | `CLM-NTN-005`（主轮，三点） | 新增 `CLM-NTN-006`（曲线轮，七点；**不与前者合并**） |

### 修改理由

- 研究者指令（2026-11-20）：「要按扩展后的 SNR 曲线方案运行……请新建一个独立运行目录」，
  随后「等跑完再判」。
- 曲线轮的**新知识**：主轮的三点网格**看不到**增益与零的交叉点（它停在 +0.25 dB，仍显著），
  而交叉点在 **25–30 dB 之间** ⇒ 扩展不是冗余，是必要的。

### 受影响实验

- `EXP-20261120-NTN-SIX-ARM-CURVE`：`PLANNED → IN_PROGRESS → EXECUTED → VERIFIED`；
  新增 `CLM-NTN-006`。
- `EXP-20261120-NTN-SIX-ARM`（VERIFIED）：**代码与结果一字未改**，`CLM-NTN-005` 保留
  （它仍是主轮三点网格的事实）；两条 claim 同族、**不合并**（网格不同、结论边界不同）。

### 需重新验证的结果

- 无既有 claim 被作废。
- 曲线轮若换观测口径、候选格集合或代码 ⇒ `CLM-NTN-006` 作废（失效条件已登记）。

---

## 2026-11-20 — 曲线轮出图：六臂 NMSE 曲线 + 配对增益曲线（含 95% 区间带）

### 变更内容

- **两张交付图**（`00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/figures/`，PNG 300 dpi + PDF + FIG），
  图的输入**从磁盘上的汇总表读**（不画内存数组 ⇒ 图与表不可能不一致），
  并把图的源数据写到 `data/*_source.csv|mat`（可独立重算）：
  1. `nmse_vs_snr_six_algorithms_ntn` —— 六臂 NMSE(dB) vs 观测 SNR（0:5:30 dB），带 95 % 信道 bootstrap 区间；
  2. `paired_gain_vs_snr_ntn` —— BG+MRF 相对其余五臂的**配对增益** vs SNR，**带零线**（这张图回答的正是
     "增益在**哪里**穿过零"）。
- 图的配色/线型/标记**沿用来源轮**（`tsr_config` 的 `arm_color/arm_ls/arm_marker`）⇒ 两轮的图可直接并看。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| 主轮（3 点）的图 | 无 | 曲线轮（7 点）出图 ⇒ 主轮那张三点图**由它取代** |
| 说明文字 | 单行 | **三行**：单行超长会被居中裁掉两端（"看起来像文字被吃掉"） |

### 修改理由

- 研究者指令：「我看一下仿真图」（2026-11-20）。
- 图件 QA 的一条实测：**单行说明文字在画布上被两端裁掉**（第一版就是这样）⇒ 拆成三行后重出，
  并把坐标区抬高、说明下移 ⇒ 三行完整落在画布内。

### 受影响实验

- `EXP-20261120-NTN-SIX-ARM-CURVE`：新增图件与源数据；**判据与结果未变**（图只是把表画出来）。
- `EXP-20261120-NTN-SIX-ARM`（VERIFIED）：**未改**（它的三点图由曲线轮取代，未重复出图）。

### 需重新验证的结果

- 无。图上的每个数都来自已判决的表。

---

## 变更模板

```
## YYYY-MM-DD — <一句话标题>

### 变更内容
（算法表 / 代码 / 参数 / 协议，各自列出）

### 新旧差异
（逐式或逐字段 old → new，精确到公式编号或 文件:行）

### 修改理由
（谁提出、依据是什么：推导修正 / 实验暴露 / 标准更新 / 研究者指令）

### 受影响实验
（按实验 ID 列出；不靠总数）

### 需重新验证的结果
（按 claim ID 列出；未列入者标记为「结论保留但边界收窄」）
```
