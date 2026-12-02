# 生成器保真与验收套件的对账（`EXP-20261122-NTN-SECOND-FAMILY`）

## 1. 门 G1：本轮的生成器副本**逐位复现**冻结轮的交付件

- 本轮的 `channel_gen/` 是
  `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112` 的**逐位副本**
  （`src/`、`tools/`、`tests/`），**只有 `protocol/CONFIG.json` 不同**。
- 用**第一族**的配置跑这份副本 ⇒ 产出的 40 个信道文件与冻结轮的交付件
  **逐字段、逐位相同**：**366 次字段比较，0 次失败**。
- 逐字段比较的结果：`results/fidelity_gate.csv`（每行一个字段一个 case）。
- ⇒ 「**只改登记的场景参数，不改生成器的数学**」是**被证明的**，不是声明的。

## 2. 生成器自带验收套件：第一族**控制组** vs 第二族

| 运行 | 结果 |
|---|---|
| **第一族控制组**（同一份副本 + 第一族的 `CONFIG.json`） | **55/55 PASS** |
| **第二族**（本轮） | 25 PASS + 3 RECONCILED，**0 FAIL** |

## 3. 三条**族一专属的硬编码参照**的重新推导

冻结生成器的验收套件里有三条参照是**写死给第一族**的期望值；
它们随场景变化而失效，但**实测值是对的**。逐条重新推导：

- **`C05`** — 实测 `3.5400660181039711e-10`，重新推导的参照 `[0;12.891526;13.177847;102.06518]`
  - the family-1 hard-coded reference (0, 33.1363, 33.8723, 262.3479 ns) is the family-1 scaling; the family-2 reference is the tabulated normalised delays scaled by DS/rms = 1.77838688021595e-08 s, and the delivered delays match it to 3.54e-10 ns
- **`A_P9b`** — 实测 `41`，重新推导的参照 `41.474033`
  - the family-1 hard-coded reference (-6) is the signed cell of 2*f_sat/Delta_nu = 681.4740 cells at 50 deg; at 30 deg f_sat = 39930.119129 Hz and the signed cell is 41.4740
- **`A_P9d`** — 实测 `-43`，重新推导的参照 `-43.262983`
  - the family-1 hard-coded reference (-3) is the signed cell of f_sat/Delta_nu = 340.7370 cells at 50 deg; at 30 deg it is -43.2630

逐条结果见 `results/generator_checks_reconciliation.csv`。

## 4. 处置

**生成器的源代码一个字也没有改**（它是只读的，而且改它会作废门 G1）。
这三条参照的失效被**登记、解释并重新推导**，而不是被「修掉」。

## 5. 第一族控制组的数据放在哪里

`channel_gen_fam1/` 是**控制组**：同一份生成器副本 + **第一族**的 `CONFIG.json`。
它跑出来的 40 个 case 文件与冻结轮的交付件**逐字段逐位相同**（门 G1），
因此它们与上游轮次的数据是**内容等价**的，**本轮不重复保存这 210 MB**：
`channel_gen_fam1/data/cases/` 已删除，**需要时用第一族的配置重跑
`ns_run_cases(channel_gen_fam1)` 即可完整再生（约 2 分钟）**，
控制组自己的验收套件（`channel_gen_fam1/checks.txt`，**55/55 PASS**）与它的
`protocol/CONFIG.json` 都留在盘上。
