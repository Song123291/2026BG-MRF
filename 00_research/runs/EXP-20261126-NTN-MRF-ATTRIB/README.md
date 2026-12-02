# EXP-20261126-NTN-MRF-ATTRIB —— BG+MRF 在 NTN 上的增益归因

**帧内结构先验的净贡献分解：邻接耦合 / 边际先验 / 推断引擎**

- 算法版本：`ALG-SIXARM-REPAIRED-v1.0`
- 上游（只读）：`项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111`、
  `项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029`、
  `项目迁移/experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104`、
  `项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110`
- 本轮报告：`report/REPORT_ZH.md`（**数字全部从交付表读出**）
- 本轮契约：`card.md`（七段式任务卡）、`config_snapshot.yaml`（含预登记假设块）
- 冻结清单：`protocol/FROZEN_SHA256.csv`（三列：identity_group / affects_per_case_results / rule）
- 独立复算判决：`checks.txt`（五段式，含三个故障注入）

---

## 1. 本轮做什么 / 不做什么

**做**：把 NTN 六臂的头条「`BG+MRF` 相对 `BG`」分解为**邻接耦合**、**边际先验**与**推断引擎**
三条**可加**路径，并给出「二维结构先验在什么目标上才有净贡献」的机制量。

**不做**（显式边界，写在任务卡 §14）：
未知漂移率的联合估计器；DSE / 时延漂移建模；ICI / 同步 / 相位噪声 / 量化；BER / BLER；
**绝对 NMSE 电平与 TDL-C 那张六臂图并列**；结论**不跨信道族**推广。

---

## 2. 七臂与三条可加路径

| 臂 | 引擎 | 耦合 | 先验边际 | 角色 |
|---|---|---|---|---|
| `BG` | `tud_solve` | 关 | 固定 `sigmoid(-2·0.4) = 0.3100` | **生产臂（头条参照）** |
| `BG_matched` | `tud_solve` | 关 | 对齐到 MRF 先验的逐节点边缘 | 边际效应（BG 侧） |
| `MRF_tud` | `tud_solve` | 开（`β = 0.3`，不学） | 固定 `0.3100` | 同引擎纯耦合效应 |
| `MCL_fixed_nocpl` | `mcl_run` | 关（`β ≡ 0`） | 固定 `η ≡ 0.4` | 引擎项 |
| `MCL_learn_nocpl` | `mcl_run` | 关（`β ≡ 0`） | 在线学 `η` | 边际学习项 |
| `BG+MRF` | `mcl_run` | 开（`β` 在线学） | 在线学 `η` | **生产臂（头条处理）** |
| `MCL_permuted` | `mcl_run` | 开 | 在线学 `η` | **负控**：随机置换的观测 |

```
头条总计 (BG+MRF − BG)  =  A 耦合  +  B 边际学习  +  C 引擎      （恒等式，机检到 1e-9 dB）
```

---

## 3. 口径声明（必须随任何结论一起出现）

1. **本轮测的是「归因」，不是「新方法」**：不提出新算法、不改任何上游冻结件、不改评价口径。
2. **上游一律只读**：本轮需要改动的一切都在**本轮本地副本**里；
   两个本地 MCL 副本相对上游的逐行 diff 落在 `evidence/mcl_copy_diff.csv`，
   且**生产臂逐位等于上游 `nt6_mcl_arm`**（验收门 G6）。
3. **代理口径不变**：目标是**整数格路径栅格**（`OI-008`），**绝对 NMSE 电平不可与 TDL-C 那张图并列**（`TIV-007`）。
4. **新信道 = 新种子**：本轮的信道 / 观测噪声 / 算子 / 置换 / bootstrap 种子全部换新
   （`protocol/SEEDS.csv`）⇒ 本轮是一次**新的、独立的**分解测量。
5. **不得把「耦合的净贡献」说成「邻接信息量」**：耦合同时改变先验边际，这两件事分开报告。

---

## 4. 目录

```
card.md                 任务卡（13 字段 + 预登记假设）
config_snapshot.yaml    冻结的配置快照（含 hypotheses: 块，计入 config_hash）
parameters.csv          参数表（item,value,unit,identity_class,source）
protocol/               FROZEN_SHA256.csv（三列清单）、GROUP_IDENTITIES.csv、
                        SEEDS.csv（种子登记表，与 channel_gen/protocol/SEEDS.csv 逐字节相同）、
                        SEED_REGISTRY_CHECK.csv（与本轮种子的重叠核对，同上）
src/                    实现（参与身份）；tools/ 诊断（不参与身份）
tests/                  上游 `nt6_mcl_arm` 的逐字节副本（忠实性参照）
channel_gen/            本轮自带的信道生成器副本（第二族生成器逐字节副本，只换种子）
results/                per_case_all.csv（冻结的 28 列 schema）、gains_by_snr.csv、
                        decomposition.csv、case_structure.csv、summary_by_snr.csv、
                        gains_all_by_snr.csv、case/、diag_slot/、structure/、checks_table.csv
                        【Block B】per_case_offgrid.csv、gains_offgrid_by_snr.csv、offgrid_structure.csv
figures/                F1 分解瀑布、F2 配对增益、F3 邻接结构、F4 各臂 NMSE
data/                   图件的源表副本
evidence/               mcl_copy_diff.csv（本地 MCL 副本相对上游的逐行 diff）
report/                 中文报告（数字从交付表读出）
logs/                   运行日志
checks.txt              五段式独立复算判决
```

---

## 5. 怎么重跑

```powershell
matlab -batch "addpath('src'); attr_main('SMOKE');"
matlab -batch "addpath('src'); attr_main('MAIN');"
matlab -batch "addpath('src'); attr_main('STATS');"
matlab -batch "addpath('src'); attr_main('CHECKS');"
matlab -batch "addpath('src'); attr_main('FIGURES');"
matlab -batch "addpath('src'); attr_freeze(pwd);"
```

`maxNumCompThreads` 必须保持 **6**（上游身份要求）。
冻结用本轮自己的 `tools/attr_freeze.m`（写三列清单与身份）。
**配置哈希用项目的规范算法封**：`tools/attr_seal_config_hash.py` 调技能库自己的
`ralib.snapshot_config_hash`（**解析后**的快照、排除 `config_hash` 字段本身），
与项目审计门 `audit_parameters.py` 重算的是**同一个**函数 ⇒ 不会再出现
「recorded != recomputed」。它也是**幂等**的：跑两次字节不变。

---

## 6. 暂停与续跑（2026-11-26 20:20 暂停）

主跑被**主动暂停**（另一个会话的 MATLAB 占满了机器 ⇒ 216 s/槽位 ⇒ Block A 约 17 h）。

- **已完成 18 个槽位**（`results/case/`，MAIN01–MAIN03 的若干 SNR），**逐槽位存检查点**。
- **续跑已验证**：`attr_run(C,{'MAIN01'},0,true)` ⇒ 「MAIN01_S00: reused」，0 重算、1.4 s ⇒
  检查点的**输入哈希**与现在重算的一致 ⇒ 续跑不会重做任何已完成的槽位。
- **续跑命令**（与首次跑完全一样）：
  ```sh
  sh tools/run_main.sh          # Block A，然后 Block B，顺序执行、绝不并发
  ```
  ⚠️ **绝不并发跑两个 MATLAB 实例**：观测的输入哈希对 BLAS 线程调度敏感，
  且「断点续跑」只看哈希、**发现不了**另一个进程正在写同一个文件。
- **中断是可见的**：`logs/main.log` 的最后一行是 MATLAB 被杀的 `ERROR: … Exit Status: 0xffffffff`
  ⇒ 日志里不会留下「看起来正常」的假象。
- 跑完后的收尾链：`sh tools/finalize.sh`（重新冻结 → 统计 → 判决 → 图件 → 图件 QA → 报告 → 档案 → 机检）。

---

## 7. 结论摘要（2026-11-27，`CLM-NTN-016` / `OI-015`）

**Block A（整数格路径栅格代理；40 新信道 × 7 SNR × 7 臂 = 1960 拟合，0 失败）**

| SNR | 头条总计 | A 邻接耦合 | B 边际先验学习 | C 推断引擎 |
|---|---|---|---|---|
| 0 dB | **+11.49** | **+0.79**（6.9%） | **+10.64**（92.6%） | +0.07（0.6%） |

闭合残差 ≤ 1.8e-15 dB（恒等式；另用 Python 从逐例表独立重算过一遍）。

**Block B（分数/连续真值世界；1120 拟合，0 失败）**：耦合净贡献 **+0.998** [+0.717, +1.285]；
**真邻接 vs 随机邻接 +0.935** [+0.631, +1.262]（连续目标的相邻占用对中位 10 vs 随机放置期望 0.356）。

**四条预登记假设**：H1 成立；**H2 被否证**（负控区间只在 7 个 SNR 点中的 5 个上跨零，
**5 dB / 15 dB 上不跨零**）；**H3 被否证**（耦合在整数格代理上净贡献小但显著为正）；
H4 成立。

⇒ **头条的约 93% 来自先验边际的标定，不是二维邻接信息**；
⇒ **可发表的规则**：耦合是否传递邻接信息，**由目标上是否真的存在相邻占用对决定**
（整数格代理中位 1 / 随机期望 0.05 ⇒ 多半不传递；连续真值中位 10 / 随机期望 0.36 ⇒ 传递）；
⇒ **表述必须分因**：「结构先验带来增益」与「耦合只是正则化」都要按上面的判决改写。
