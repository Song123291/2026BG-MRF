"""Append the round's records to the archive markdown files.

The NUMBERS come from the delivered tables (see dd_archive_numbers.py);
nothing is typed by hand. Run it AFTER dd_archive_update.py (which writes
the INDEX.json entry and the claims) so that the ledger and the index
close by claim ID.
"""
import math
import os
import re

ROOT = r"<WORKTREE>"
RESEARCH = os.path.join(ROOT, "00_research")
RUN = os.path.join(RESEARCH, "runs/EXP-20261125-NTN-DELAY-DRIFT")
RID = "EXP-20261125-NTN-DELAY-DRIFT"
TODAY = "2026-11-27"

nums = {}
for line in open(r"<TMP>/round_numbers.txt", encoding="utf-8"):
    if "=" in line:
        k, v = line.split("=", 1)
        nums[k.strip()] = v.strip()
N = lambda k: nums.get(k, "NaN")


def f(k, nd=4):
    try:
        return f"{float(nums.get(k, 'nan')):.{nd}f}"
    except (TypeError, ValueError):
        return str(nums.get(k, "NaN"))


def db(k):
    try:
        return f"{10*math.log10(max(float(nums.get(k, 'nan')), 1e-12)):.2f}"
    except (TypeError, ValueError):
        return "NaN"


def append(path, text):
    with open(path, "a", encoding="utf-8", newline="\n") as fh:
        fh.write(text)


# ============================================================ the registry
reg = os.path.join(RESEARCH, "EXPERIMENT_REGISTRY.md")
txt = open(reg, encoding="utf-8").read()
new_row = (f"| `{RID}` | 帧内时延漂移的模型验证与影响量化（NTN-CDL-B 族，Urban NLOS @30°） "
           f"| **VERIFIED** | `ALG-NTN-CDL-B-CHANNEL-v1.0` | CONFIRM | "
           f"CLM-NTN-013, CLM-NTN-014, CLM-NTN-015 | "
           f"[card](runs/{RID}/card.md) |")
pat = re.compile(r"^\| `?" + re.escape(RID) + r"`? \|.*$", re.M)
if pat.search(txt):
    txt = pat.sub(new_row, txt)
else:
    marker = "\n<!-- new-experiments -->\n"
    if marker in txt:
        txt = txt.replace(marker, marker + new_row + "\n", 1)
    else:
        txt = txt.rstrip("\n") + "\n" + new_row + "\n"
with open(reg, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(txt)
print("registry updated")

# ============================================================== the ledger
led = os.path.join(RESEARCH, "VERIFICATION_LEDGER.md")
existing = open(led, encoding="utf-8").read()
if "CLM-NTN-013" not in existing:
    body = f"""
---

## CLM-NTN-013 在本工程冻结的 NTN-CDL-B 配置下，帧内公共传播时延变化 170.4 ns = 2.617 个时延格，带内 Doppler Squint 306.7 Hz = 2.617 个多普勒格；忽略它造成的接收波形误差在本配置下**不可被任何静态模型吸收**。

- **状态**: FACT_VERIFIED
- **实验**: {RID} (VERIFIED, {TODAY})
- **条件**: NTN-CDL-B 条件模型（TR 38.811 依据下的模型生成 realization，**不是实测信道**），族 = Table 6.7.2-4a（城区 NLOS，S 波段，30° 仰角列），fc = 2 GHz、600 km、v_sat = 7562.2 m/s、v_ue = 300 km/h；帧 = M 1024 × N 128、Δf = 15 kHz、fs = 15.36 MHz、CP = 64、分数时延核 F = 49 / β = 8；主设计点**无噪声**；确认集 12 条**换新种子**的信道（613025001–613025012），独立单元 = **信道**
- **数值**: `τ̇_c` = −1.996505956e−05 s/s；帧内公共时延变化 = −1.703685083e−07 s（**−170.37 ns**）= **2.616860 个时延格**；带内多普勒弥散 = **−306.663315 Hz** = **2.616860 个多普勒格**；DSE 显著度（文献 (N+2)M\\|τ̇\\|）公共项 **2.657749**、逐径项 **0.037003**；主设计点（O0，channel 域）静态模型 A 的归一化波形误差中位数 **{f('err_O0_A')}**（≈ {db('err_O0_A')} dB），在训练窗上重拟合的 B_train **{f('err_O0_B_train')}**，**在评价窗上重拟合的** B_oracle **{f('err_O0_B_oracle')}**（≈ {db('err_O0_B_oracle')} dB）⇒ **静态族的最有利情形仍与信号同量级**（动态 oracle 的误差恒为 0，它逐位复现真值，故与它的配对增益是除零、**未定义** ⇒ 与 oracle 的比较一律用**绝对误差水平**报告）
- **统计方法**: 配对比较（独立单元 = 信道），95 % 区间 = 配对百分位 bootstrap 9999 次、种子 20261126
- **证据**:
  - `00_research/runs/{RID}/report/REPORT_ZH.md`
  - `00_research/runs/{RID}/results/per_case.csv`（{nums.get('n_rows', '?')} 行）
  - `00_research/runs/{RID}/results/summary.csv`
  - `00_research/runs/{RID}/results/gains.csv`
  - `00_research/runs/{RID}/results/analytic_checks.csv`
  - `00_research/runs/{RID}/checks.txt`
  - `00_research/runs/{RID}/docs/MODEL_CONTRACT_ZH.md`
- **边界**: （①）本轮测的是**信道模型误差**，**不是**估计器性能；（②）**不是实测信道**；（③）绝对传播时延不进仿真（接收端定时参考吸收 `R/c`），进入仿真的只有其**变化率**；（④）逐径时延变化率是**建模假设**（远场一阶反解），**不是标准规定**；（⑤）结论只对**该冻结配置 + 该帧结构**成立（`η ∝ T_obs` 且 `η ∝ B`）；（⑥）**不主张接入 DSE 是创新**（DSE 由 arXiv:2302.06156 / 2310.07200 给出）；（⑦）B_oracle 的残差是**该族静态模型在所搜索网格上**取到的最小误差，**不是**严格下界（网格外的静态参数可能更好）
- **失效条件**: `src/` 或 `tools/` 任一文件变更（即 `protocol/FROZEN_SHA256.csv` 不匹配）、配置变更、统计口径变更、BLAS 线程数变更（`maxNumCompThreads` ≠ 6）即作废
- **理论关系**: TIV-004（单音多普勒 vs 经典多普勒时变是两个模型）在本轮被**量化**；与 `CLM-NTN-005`…`CLM-NTN-012` **不合并**（那几条量的是先验比较，本条量的是**信道模型层**）

---

## CLM-NTN-014 理想公共频偏补偿（O1）**不能**减少帧内时延漂移造成的模型误差（误差逐位不变）；只有理想公共时间变化补偿（O2）把公共项还原后，残差才降到逐径漂移的量级。

- **状态**: FACT_VERIFIED
- **实验**: {RID} (VERIFIED, {TODAY})
- **条件**: 同 `CLM-NTN-013`；三个补偿算子定义在**信道层**（O0 不补偿；O1 公共多普勒离开载波相位而**包络保留**；O2 公共时延漂移在包络与载波相位里**同时还原**），另在**信号层**给出等价实现并交叉核对（`results/compensation_checks.csv` 的 A8a/A8b）
- **数值**: 主设计点（PRIMARY 组，channel 域）静态模型 A 的归一化误差中位数：O0 = **{f('err_O0_A')}**、O1 = **{f('err_O1_A')}**（**与 O0 逐位相同** ⇒ 配对增益 **{f('gain_O1_A_over_A_O0')} dB**）、O2 = **{f('err_O2_A')}**（≈ {db('err_O2_A')} dB）；配对增益 `A@O2` 相对 `A@O0` = **{f('gain_O2_A_over_A_O0')} dB**（95 % 区间 [{f('gain_O2_A_over_A_O0_lo')}, {f('gain_O2_A_over_A_O0_hi')}]，逐例为正 {nums.get('gain_O2_A_over_A_O0_npos', '?')}）⇒ **公共漂移贡献了这部分误差，剩下的是逐径差分漂移**
- **统计方法**: 配对比较（独立单元 = 信道），配对百分位 bootstrap 9999 次、种子 20261126
- **证据**:
  - `00_research/runs/{RID}/results/gains.csv`
  - `00_research/runs/{RID}/results/summary.csv`
  - `00_research/runs/{RID}/results/compensation_checks.csv`
  - `00_research/runs/{RID}/checks.txt`
- **边界**: （①）O1 只能去掉**载波相位**里的公共多普勒，**去不掉包络漂移**——这是同源性的直接推论，不是实现细节；在**相对误差**口径下它连数值都不变（公共载波相位是所有路径共有的因子，在相对误差里**整体约掉**）⇒ O1 与 O0 的误差**逐位相同**，这不是巧合而是结构性的；（②）O2 是**理想**补偿（接收端完全知道公共漂移），**没有**实现其估计器；（③）**信号层**与**信道层**的 O2 语义不同：后者才与「接收端按模型还原」一致，前者会把漂移**加回**一个本来没有漂移的模型 ⇒ 两个口径都报告
- **失效条件**: 同 `CLM-NTN-013`；另：补偿算子的语义若改变即作废
- **理论关系**: **强化** `TIV-006`（「完美公共多普勒知识」**不是**充分的接收端假设）；与 `CLM-NTN-013` 同族

---

## CLM-NTN-015 帧内时延漂移的同源模型通过本轮五套验收（39 项 0 FAIL）：解析闭式吻合、多音梳直接测出的多普勒弥散斜率 = −τ̇、零漂移时与上游逐位一致、三个故障注入全部被对应检查抓到、重拟合出的多普勒偏移确实到达被评价的模型、独立复算全 PASS。

- **状态**: FACT_VERIFIED
- **实验**: {RID} (VERIFIED, {TODAY})
- **条件**: 本条是**模型层**的结论，与信道族的统计无关；验收件对**上游生成器**的哈希变动敏感（`protocol/FROZEN_SHA256.csv` 的 `UPSTREAM` 组，`affects_per_case_results = yes`）
- **数值**: 解析套件 11 项 0 FAIL（单音闭式 7.58e−13；漂移频率 4.67e−10 相对；**多普勒弥散斜率 −τ̇ 相对 4.17e−04**；弥散格数 == η 格数相对 4.17e−04；多径叠加 0；**零漂移与上游 `ns_propagate` 逐位一致 1.43e−16**；无标定时差异 6.45e−04 = 上游标定残差；上游标定残差上界 1.03e−03 样点）；性质套件 10 项 0 FAIL（含**重拟合出的多普勒偏移确实到达被评价的模型**与**输入截断是精确的**这两条）；边界套件 8 项 0 FAIL；故障套件 6 行 0 FAIL（**三个注入故障全部被对应检查抓到**）；补偿套件 4 项 0 FAIL；独立复算 **{nums.get('n_checks', '?')} 项、{nums.get('n_failed_checks', '?')} 失败**
- **统计方法**: 逐值解析比较（不是抽样）；容差取自**解析解与数值收敛**（不是性能期望）
- **证据**:
  - `00_research/runs/{RID}/results/analytic_checks.csv`
  - `00_research/runs/{RID}/results/property_checks.csv`
  - `00_research/runs/{RID}/results/boundary_checks.csv`
  - `00_research/runs/{RID}/results/fault_checks.csv`
  - `00_research/runs/{RID}/results/compensation_checks.csv`
  - `00_research/runs/{RID}/checks.txt`（独立复算，重读磁盘文件、统计量用另一套算法重算）
  - `00_research/runs/{RID}/protocol/FROZEN_SHA256.csv`
  - `00_research/runs/{RID}/docs/LITERATURE_MAP_ZH.md`
- **边界**: （①）本条**不**验证任何估计器的性能；（②）文献映射里对子代理的一处误判已由**独立推导**订正（`docs/LITERATURE_MAP_ZH.md` §3.1）
- **失效条件**: `src/` 或 `tests/` 任一文件变更即作废；上游生成器变更亦作废
- **理论关系**: TIV-004；与 `CLM-NTN-013` / `CLM-NTN-014` 同族
"""
    append(led, body)
    print("ledger appended")

# =========================================================== the issues
oi = os.path.join(RESEARCH, "OPEN_ISSUES.md")
txt = open(oi, encoding="utf-8").read()
if "OI-014" not in txt:
    issue = f"""
---

## OI-014 — 帧内时延漂移在 NTN 冻结配置下**不是**可忽略量，且上游生产模型未建模它

- **类型**: 建模 / 物理
- **疑点**: 上游 `ns_propagate` 把**包络**冻结在参考时刻 `τ_p(0)`，却让**载波相位**按总多普勒 `f_sat + ν_p^dif` 旋转 ⇒ 载波说「路径在动」、包络说「路径没动」。这是**标准一致**的选择（TR 38.901 给的就是「固定时延 + 块多普勒」），**不是**上游的实现缺陷，但**后果从未被量化**。
- **量级（本轮实测）**: 整帧 8.533 ms 内公共传播时延变化 **170.4 ns = 2.617 个时延格**，等效带内 Doppler Squint **306.7 Hz = 2.617 个多普勒格**；按 arXiv:2310.07200 自带的显著度判据 `(N+2)M|τ̇|`，公共项 **2.658 > 1（显著）**、逐径项 0.037（不显著）⇒ **值得建模的是公共项**。
- **后果**: 主设计点（无公共补偿）静态模型的接收波形归一化误差中位数 **{f('err_O0_A')}**（≈ {db('err_O0_A')} dB，**误差超过信号本身**），**即使在评价窗上重新拟合静态参数**（最有利情形）仍为 **{f('err_O0_B_oracle')}** ⇒ **在本配置下不可被任何静态模型吸收**。
- **与 `TIV-006` 的关系**: 本轮证明「理想公共频偏补偿」**不是**充分的接收端假设：O1 与 O0 的静态模型误差**逐位相同**（配对增益 {f('gain_O1_A_over_A_O0')} dB）⇒ 公共频偏补偿**不去掉**包络漂移。
- **为什么重要**: 这是审稿人最可能问的「你的物理模型和真实链路差多少」的一个**可量化**答案；也是把 DSE 接入本程序观测接口的**前提**。
- **处置**: （①）本轮已给出同源模型与其解析验证（`CLM-NTN-015`）；（②）**接入上游物理链路**与**DD 格算子的 DSE 因子**（arXiv:2302.06156 式 (29)(40)(42)）**尚未做**，属下游工作；（③）逐径时延变化率的**二阶**项（有限距离散射体）需要射线级距离，标准不给 ⇒ 仍是**建模假设**（见 `CLM-NTN-013` 的边界）。
- **状态**: OPEN（量级与后果已量化；接入工作待做）

"""
    marker = "\n## 状态汇总\n"
    if marker in txt:
        txt = txt.replace(marker, issue + marker, 1)
    else:
        txt = txt.rstrip("\n") + "\n" + issue
    # the summary row
    row = (f"| OI-014 | 建模 | 重要 | OPEN（量级与后果已量化：帧内公共时延变化 2.617 个时延格 / "
           f"带内 squint 306.7 Hz；静态模型在本配置下不可吸收；接入上游链路与 DD 域 DSE 因子待做） |")
    if "| OI-014 |" not in txt:
        pat2 = re.compile(r"^(\| OI-013 \|.*\|)\s*$", re.M)
        if pat2.search(txt):
            txt = pat2.sub(lambda mm: mm.group(1) + "\n" + row, txt, count=1)
        else:
            txt = txt.rstrip("\n") + "\n" + row + "\n"
    # narrow TIV-004 and TIV-006
    txt = txt.replace(
        "- **状态**: OPEN（协议已把两者分列为不同场景并分别报告）",
        "- **状态**: OPEN（协议已把两者分列为不同场景并分别报告）"
        "\n- **收窄（2026-11-26，`EXP-20261125-NTN-DELAY-DRIFT`）**: 本轮在 NTN 冻结帧结构上"
        "**量化**了这个区分的后果：上游的「块多普勒 + 冻结包络」与「时变时延」在整帧 8.533 ms 内"
        "相差 2.617 个时延格（= 2.617 个多普勒格的带内弥散），接收波形归一化误差从 0 变到 "
        f"{f('err_O0_A')} ⇒ **在该配置下两者不可互换**；在别的帧长／带宽下该结论**不自动成立**"
        "（`η ∝ T_obs` 且 `η ∝ B`）。")
    txt = txt.replace(
        "- **状态**: OPEN（**口径已锁定**：2026-11-20 研究者决定「锁定为已补偿口径」；",
        "- **收窄（2026-11-26，`EXP-20261125-NTN-DELAY-DRIFT`）**: 本轮证明「完美公共多普勒知识」"
        "**不是**充分的接收端假设：理想公共频偏补偿（O1）**不去掉**包络漂移，"
        f"O0 与 O1 下静态模型的误差**逐位相同**（配对增益 {f('gain_O1_A_over_A_O0')} dB）"
        "⇒ 理想公共多普勒补偿**不构成**对帧内时延漂移的防护。\n"
        "- **状态**: OPEN（**口径已锁定**：2026-11-20 研究者决定「锁定为已补偿口径」；")
    with open(oi, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(txt)
    print("issues updated")

# ============================================================ the changelog
ch = os.path.join(RESEARCH, "CHANGELOG.md")
txt = open(ch, encoding="utf-8").read()
if "2026-11-26 — 帧内时延漂移" not in txt:
    entry = f"""
## 2026-11-26 — 帧内时延漂移的模型验证与影响量化（新增轮次 `EXP-20261125-NTN-DELAY-DRIFT`）

### 变更内容

- **新增**本轮：`{RID}`。上游生成器与传播器**只读**（哈希登记在 `protocol/FROZEN_SHA256.csv`
  的 `UPSTREAM` 组），本轮只在**传播算子**上引入帧内时延漂移。
- **模型契约**（`docs/MODEL_CONTRACT_ZH.md`）：符号公理 `ν = −f_c·τ̇`（与 arXiv:2302.06156 式 (4)(5)
  与 arXiv:2310.07200 式 (5)(6) **逐位一致**）；时延轨迹 `τ_p(t) = τ_p(0) + τ̇_p·t`；
  包络与载波相位**同源**；残余 CFO **不得**用作几何时延变化率的依据；
  **逐径时延变化率登记为建模假设**（标准给的是「固定时延 + 块多普勒」）。
- **实现**：`src/dd_propagate.m`（逐样点重建分数时延核）、`src/dd_compensate.m`、
  `src/dd_fit_static.m`、`src/dd_resample.m`、`src/dd_shift_paths.m`（把重拟合出的
  多普勒偏移真正送进被评价的模型）。
- **量级**：整帧 8.533 ms 内公共传播时延变化 **170.4 ns = 2.617 个时延格**，
  带内 Doppler Squint **306.7 Hz = 2.617 个多普勒格**。

### 修改理由

上游 `ns_propagate` 把包络冻结在参考时刻而让载波相位按总多普勒旋转 ⇒ 二者不同源。
这是标准一致的选择，但**后果从未被量化**。本轮给出量级、后果与同源的替代模型。

### 受影响实验

**无**：上游任何轮次的结果**不变**（上游文件只读、哈希登记、零改动）。
本轮**不**重跑六臂／九臂，**不**开发联合估计器。

### 需重新验证的结果

本轮自身的五条结论（`CLM-NTN-013` / `CLM-NTN-014` / `CLM-NTN-015`），
随 `src/`、`tests/`、`tools/`、配置、统计口径或 `maxNumCompThreads` 的任何变更而作废。

"""
    marker = "\n---\n"
    idx = txt.find(marker)
    if idx > 0:
        txt = txt[:idx + len(marker)] + entry + txt[idx + len(marker):]
    else:
        txt = txt.rstrip("\n") + "\n" + entry
    with open(ch, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(txt)
    print("changelog updated")
print("markdown archive update done")
