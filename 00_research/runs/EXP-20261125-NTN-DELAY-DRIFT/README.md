# EXP-20261125-NTN-DELAY-DRIFT

**帧内时延漂移的模型验证与影响量化**（NTN-CDL-B 族，Urban NLOS @ 30°）

- 算法版本：`ALG-NTN-CDL-B-CHANNEL-v1.0`
- 上游（只读）：`00_research/runs/EXP-20261122-NTN-SECOND-FAMILY/channel_gen`
- 本轮报告：`report/REPORT_ZH.md`
- 本轮契约：`docs/MODEL_CONTRACT_ZH.md`（物理约定）、`docs/LITERATURE_MAP_ZH.md`（文献映射）
- 冻结清单：`protocol/FROZEN_SHA256.csv`；盖章快照：`config_snapshot.yaml`
- 独立复算判决：`checks.txt`

---

## 1. 本轮做什么 / 不做什么

**做**：帧内时延漂移的**模型**是否正确、忽略它有多大**模型误差**、以及在公共频偏补偿之后它是否仍值得建模。

**不做**（显式边界，写在任务卡 §0）：
未知漂移率的联合估计器；六臂／九臂完整性能重跑；DD 格算子的 DSE 修正；off-grid／残余频偏的联合失配。

---

## 2. 口径声明（必须随任何结论一起出现）

1. **本轮测的是模型误差，不是估计器性能。** 这里的「误差」是接收波形层面的归一化误差
   （`rel_err_waveform_*`），与 NMSE 意义上的估计误差**不是同一个量**。
2. **上游信道生成器只读。** 路径表完全来自上游；本轮只在**传播算子**上引入时延漂移。
   ⇒ 结论只对**该冻结信道配置 + 该帧结构**成立。
3. **绝对传播时延不进仿真**（接收端定时参考吸收 `τ_abs = R/c`）；进入仿真的只有它的变化率。
4. **公共频偏补偿 ≠ 时延漂移补偿。** O1 只去掉载波相位里的公共多普勒；包络漂移原样保留。
5. **不主张接入 DSE 是创新。** DSE 的概念与 OTFS 输入–输出关系由
   arXiv:2302.06156 与 arXiv:2310.07200 给出；本轮做的是**本工程配置下的模型验证与影响量化**。
6. **不用残余 CFO 反推几何时延变化率**（理由见模型契约 §2.5）。
7. **逐径时延变化率是建模假设**，不是标准规定（模型契约 §4）。
8. **与动态 oracle 的比较用绝对误差水平，不用配对增益。** oracle 逐位复现真值，其误差**恒为 0**，
   于是 `10log10(err_A) − 10log10(err_C)` 是**除零、未定义**；三条预登记假设因此都落在
   **两个误差都严格为正**的臂之间。
9. **O1 在相对误差口径下与 O0 逐位相同，这是结构性的、不是数值巧合。** 公共载波相位是**所有路径共有**的
   一个因子，在相对误差里**整体约掉**；没被约掉的是**包络**漂移（逐路径不同）。
   ⇒ 「公共频偏补偿去不掉包络漂移」这句话在**任何**相对误差口径下都成立。
10. **B_oracle 的残差不是严格下界**：它是**该族静态模型在所搜索网格上**取到的最小误差；
    网格外的静态参数可能更好 ⇒ 只能作为「同族静态模型的最有利情形」报告。

---

## 3. 目录

```
card.md                 任务卡（13 项 + 预登记假设）
config_snapshot.yaml    冻结的盖章快照（假设在这里，事后改不动）
parameters.csv          参数表（item, value, source）
checks.txt              独立复算判决（五段式）
docs/                   模型契约、文献映射
protocol/               CONFIG_DRIFT.json、UPSTREAM_CONFIG.json、FROZEN_SHA256.csv
src/                    实现（参与身份哈希）
tests/                  五套验收 + 独立复算
tools/                  驱动、统计、图件、冻结（tools/debug/ 是调试脚本，不参与身份）
results/                逐例表、统计表、验收表
figures/                图件
report/                 中文报告
logs/                   运行日志
```

---

## 4. 怎么重跑

```powershell
# 1. the five acceptance suites (the fault fixtures run FIRST)
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_run_tests(pwd)"
# 2. the controlled impact experiment (70 cases; the table is written incrementally)
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_run_cases(pwd)"
# 3. the derived tables (summary / per-case gate / gains)
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_make_tables(pwd)"
# 4. the parameter table and the seed registry (they are registered inputs)
matlab -batch "addpath('src'); addpath('tools'); dd_make_parameters(pwd)"
matlab -batch "addpath('src'); addpath('tools'); dd_check_seeds(pwd)"
# 5. the freeze (TWICE, see below)
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_freeze(pwd)"
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_freeze(pwd)"
# 6. the independent recomputation -> checks.txt
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_recompute_checks(pwd)"
# 7. the figures and their QA
matlab -batch "addpath('src'); addpath('tests'); addpath('tools'); dd_make_figures(pwd)"
# 8. the report's results sections (the numbers come from the delivered tables)
python tools/dd_make_report_section.py
# 9. the archive (the numbers come from the delivered tables; never typed by hand)
python tools/dd_archive_numbers.py
python tools/dd_archive_update.py
python tools/dd_archive_markdown.py
# 10. the archive-level gates (the INDEX changed -> the status file must be rebuilt)
python ../../../.claude/skills/research-algorithm-lifecycle/scripts/report_status.py
python ../../../.claude/skills/research-algorithm-lifecycle/scripts/validate_structure.py
python ../../../.claude/skills/research-algorithm-lifecycle/scripts/check_state_transitions.py
python ../../../.claude/skills/research-algorithm-lifecycle/scripts/verify_ledger.py
python ../../../.claude/skills/research-algorithm-lifecycle/scripts/verify_hypothesis_direction.py
```

**开跑前先清点进程**：同一时刻只能有**一个** `dd_run_cases` 在写同一张表
（另一个实例会把日志行覆盖掉、把 CSV 写乱）。跑完核对日志的**案例编号连续**。

`dd_freeze` **要跑两次**：第一次盖章，第二次让清单与快照的哈希自洽（盖章语义与项目的
`freeze_config.py` 相同）。`maxNumCompThreads` 必须保持 **6**（上游身份要求）。
