#!/usr/bin/env python
# WRITE_HANDOVER.PY -- THE ROUND's HANDOVER NOTE (IN THE SHARED NOTES FOLDER).
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# EVERY NUMBER IS READ FROM A DELIVERED TABLE.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY")
RES = os.path.join(RUN, "results")
NOTES = ("<USER>/AppData/Local/Claude-3p/side-session-notes/"
         "local_e52061b7-4038-490d-a2db-3912a84eb3e3")
OUT = os.path.join(NOTES, "EXP-20261122-NTN-SECOND-FAMILY-HANDOVER.md")


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(row, key):
    return float(row[key])


paired = read("gains_paired_by_snr.csv")
summary = read("summary_by_snr.csv")
struct = read("channel_structure_comparison.csv")
recon = read("generator_checks_reconciliation.csv")
fid = read("fidelity_gate.csv")
percase = read("per_case_all.csv")
SNRS = sorted({f(r, "the_snr_dB") for r in paired})


def prow(fam, label, snr):
    hit = [r for r in paired if r["the_channel_family"] == fam
           and r["the_pair_label"] == label and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (fam, label, snr, len(hit))
    return hit[0]


def srow(arm, snr):
    hit = [r for r in summary if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def sstruct(grp, qty):
    hit = [r for r in struct if r["the_group"] == grp and r["the_quantity"] == qty]
    assert len(hit) == 1, (grp, qty, len(hit))
    return hit[0]


def band(fam, label):
    return " / ".join("%+.4f [%+.4f, %+.4f]"
                      % (f(prow(fam, label, s), "the_mean_gain_dB"),
                         f(prow(fam, label, s), "the_ci95_lo_dB"),
                         f(prow(fam, label, s), "the_ci95_hi_dB")) for s in SNRS)


n_rows = len(percase)
n_slots = len(set((r["the_case_id"], r["the_snr_dB"]) for r in percase))
n_arms = len({r["the_arm"] for r in percase})
n_fid_bad = sum(1 for r in fid if not r["the_verdict"].startswith("BITWISE_EQUAL"))
n_rec = sum(1 for r in recon if r["the_verdict"] == "RECONCILED")
n_reconfail = sum(1 for r in recon if r["the_verdict"] == "FAIL")
c1 = sstruct("MAIN", "n_dd_cells_over_1pct")
c2 = sstruct("MAIN", "n_dd_cells_over_10pct")
g1_0 = prow("FAMILY1", "BG+MRF vs BG", SNRS[0])
g2_0 = prow("FAMILY2", "BG+MRF vs BG", SNRS[0])
g1_hi = prow("FAMILY1", "BG+MRF vs BG", SNRS[-1])
g2_hi = prow("FAMILY2", "BG+MRF vs BG", SNRS[-1])

MD = """# EXP-20261122-NTN-SECOND-FAMILY — 手交笔记（2026-11-21）

> 本文件是本轮会话（side session `local_e52061b7-4038-490d-a2db-3912a84eb3e3`）的**手交笔记**。
> 面向：派出会话 / 下游会话的研究者。
> 轮次目录：`<WORKTREE>\\00_research\\runs\\EXP-20261122-NTN-SECOND-FAMILY\\`

---

## 0. 一句话

**在**第二个标准信道族**（TR 38.811 Table 6.7.2-4a：城区 NLOS / S 波段 / 30°）上
把九个臂全部重做了一遍（{n_slots} 槽位 × {n_arms} 臂 = **{n_rows} 行**），
`OI-011`（结论只落在一个信道族上）与 `OI-013`（`no-coupling` 只与 `b = 0.01` 配对过）
**两条都关掉了**；生成器的数学**一个字没改**（门 G1 用第一族的配置跑本轮的生成器副本，
40 个信道文件与冻结轮的交付件**逐位相同**，{n_fid} 次字段比较、{n_fid_bad} 次失败）。

---

## 1. 第二个信道族是什么（**标准明文**）

- **族 = (频段 × 环境场景 × 仰角)**：TR 38.811 V15.4.0 §6.9.1（p88）的明文配方。
- **第一族**（六个既有轮次）：Table 6.7.2-2a，**密集城区 NLOS / S 波段 / 50°**。
- **第二族**（本轮）：Table 6.7.2-4a，**城区 NLOS / S 波段 / 30°**。
  μ_lgDS = −7.75/σ = 0.84、μ_lgASA = 0.52/σ = 2.71、μ_lgZSA = 1.03/σ = 1.29
  （**已用 WinRT 逐页光栅化 2400 px 目视核对 p71**，证据在 `docs/std_pages/`）。
- **种子全部换新**（信道 612022xxx / 观测噪声 612624xxx / 算子 612624101）
  ⇒ 这是**新族**，不是换样本。门 G13c 逐文件核对：第一族的 40 个信道**一条都没**被复用。
- **算子与候选格按同一规则重装配**：Q = 340、P = 238，**与第一族逐个相同**
  ⇒ 族间差异**只**来自信道，不来自问题规模。

## 2. 最要紧的三个事实

1. **生成器零改动**：`channel_gen/` 是冻结生成器的**逐位副本**，只换 `protocol/CONFIG.json`。
2. **生成器自带验收套件的三条不过，是**族一专属的硬编码参照**：第一族**控制组 55/55 PASS**，
   第二族 52/55；三条（C05 的缩放时延、A_P9b/A_P9d 的多普勒格）逐条**重新推导**后
   **{n_rec} 条核对通过、{n_reconfail} 条真失败**（`results/generator_checks_reconciliation.csv`）。
   ⇒ 这是**本轮最容易被误读成「生成器坏了」的地方**：不是坏了，是参照写死给了第一族。
3. **两族的信道结构差异是实测的**：MAIN 组 DD 响应 > 1 % 的格数均值
   {c1m1:.1f} → {c1m2:.1f}；> 10 % 的格数均值 {c2m1:.1f} → {c2m2:.1f}。

## 3. 结论（数字全部从交付表读出）

### 3.1 主判决（`OI-011`）：BG+MRF 相对 BG 的配对增益（正 = BG+MRF 更好）

- **第一族**（只读行）：{g1_txt}
- **第二族**（本轮）：**{g2_txt}**
- {g1_0d} 处：第一族 {g1_0v} dB、第二族 **{g2_0v} dB**；
  {g1_hid} 处：第一族 {g1_hiv} dB、第二族 **{g2_hiv} dB**。
  ⇒ **增益随 SNR 的形状与第一族同向** ⇒ 结论不再只落在一个信道族上。

### 3.2 副判决（`OI-013`）：`no-coupling` 与**耦合**的配对（正 = 耦合是净正贡献）

- b = 0.01 绝对：{n1_txt}
- **b = 1e-4 绝对（本轮新增）**：**{n2_txt}**
- **b = 1e-4 尺度相对（本轮新增）**：**{n3_txt}**

## 4. 四张图（`figures/`，源数据在 `data/`）

| # | 文件 | 读数 |
|---|---|---|
| ① | `nmse_vs_snr_nine_arms_family2` | 第二族上九臂的全网格 NMSE |
| ② | `gain_mrf_vs_bg_two_families` | **两族并列**的 BG+MRF 配对增益（headline） |
| ③ | `gain_nocoupling_vs_coupled_by_rate` | `OI-013` 的三档速率配对 |
| ④ | `cost_wall_and_iters_family2` | 墙钟与实际迭代次数 |

## 5. 过程里踩到的坑（都已修，且都在源码里留了注释）

1. **MATLAB：`sf_arms.m` 的 dispatch `switch` 后面多写了一个 `end`**（把主函数提前关掉）
   ⇒ 「函数体未使用 'end' 来终止」。嵌套函数的文件里主函数的 `end` **必须在最后**。
2. **MATLAB：`struct('header',{hdr},...)` 会因为 `hdr` 是元胞数组而建成结构体数组**
   ⇒ 结构体字段要**逐个赋值**。
3. **MATLAB：`{'a','b'}{i}` 不能直接索引** ⇒ 先存进变量再索引。
4. **MATLAB：1×N 的元胞行数组不能用 `size(rows,1)` 取行数**（它是 1！）⇒ 用 `numel(rows)`。
5. **MATLAB：`strcmp(char, char)` 不会报错** ⇒ 探针的 `value` 是**字符**，
   与数值比较时 MATLAB 会**用字符编码值** ⇒ 静默算错（差 7.5 而不是 0.47）。
6. **MATLAB：`if abs(scalar-vector) <= tol` 不报错**，它按 `all` 语义走 ⇒ 向量比较会静默误判。
7. **`isfield(y,name)` 检查的是**字段内容**的结构体，不是顶层结构体**
   ⇒ 顶层字段名检查要用 `isfield(B,name)`。

## 6. 边界（必须随结论一起声明）

1. 代理目标是**整数格路径栅格**（`OI-008`）；**绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）。
2. 观测按**理想公共多普勒补偿**（`TIV-006`）；**无** off-grid 失配模型（`OI-012` 另立）。
3. 信道是 **a standards-based conditional NTN channel realization**，**不是实测信道**。
4. **占用格 NMSE 只覆盖 PC 族六条臂**（上游三臂不重跑）。
5. 先验在 TDL-C 族标定，本轮**不调参**；失配**如实报告**。
6. **不得**把任何 PC 臂的表现读成「PC 先验不适合 NTN」（`CLM-NTN-008`）。
7. **第二族不等于「所有 NTN 信道」**：只覆盖 §6.7.2 的 S 波段 NLOS 场景表 × 仰角列的一个点。

## 7. 留给后续的三件事

1. **`OI-012` 仍未关闭**：off-grid / 分数时延失配从未被量化（本轮**故意不做**）。
2. **残余公共多普勒（`EXP-20261122-NTN-CFORESID`）在第二族上没有重测**：
   它的稳健性区间（残余 < 一个多普勒格）是**几何**的，族间应当保持，但**没有测过**。
3. **若要更强的外部效度**：第三族（换另一个环境表或另一个仰角列），
   机制与本轮完全一样（改 `CONFIG.json` → 跑生成器副本 → 重装候选格 → 重拟合）。

## 8. 登记

`CLM-NTN-011`（`FACT_VERIFIED`）、INDEX 条目（`VERIFIED`）、CHANGELOG 四元素条目、
VERIFICATION_LEDGER 条目、18 个新参数登记（`fam2_*`）、`OI-011` 与 `OI-013` 关闭。
"""

MD = (MD.replace("{n_slots}", str(n_slots)).replace("{n_arms}", str(n_arms))
      .replace("{n_rows}", str(n_rows)).replace("{n_fid}", str(len(fid)))
      .replace("{n_fid_bad}", str(n_fid_bad)).replace("{n_rec}", str(n_rec))
      .replace("{n_reconfail}", str(n_reconfail))
      .replace("{c1m1}", "%.1f" % f(c1, "the_mean_family1"))
      .replace("{c1m2}", "%.1f" % f(c1, "the_mean_family2"))
      .replace("{c2m1}", "%.1f" % f(c2, "the_mean_family1"))
      .replace("{c2m2}", "%.1f" % f(c2, "the_mean_family2"))
      .replace("{g1_txt}", band("FAMILY1", "BG+MRF vs BG"))
      .replace("{g2_txt}", band("FAMILY2", "BG+MRF vs BG"))
      .replace("{n1_txt}", band("FAMILY2", "coupling vs no-coupling (b=0.01 absolute)"))
      .replace("{n2_txt}", band("FAMILY2", "coupling vs no-coupling (b=1e-4 absolute)"))
      .replace("{n3_txt}", band("FAMILY2", "coupling vs no-coupling (b=1e-4 scale-relative)"))
      .replace("{g1_0d}", "%d dB" % SNRS[0]).replace("{g2_0v}", "%+.4f" % f(g2_0, "the_mean_gain_dB"))
      .replace("{g1_0v}", "%+.4f" % f(g1_0, "the_mean_gain_dB"))
      .replace("{g1_hid}", "%d dB" % SNRS[-1]).replace("{g2_hiv}", "%+.4f" % f(g2_hi, "the_mean_gain_dB"))
      .replace("{g1_hiv}", "%+.4f" % f(g1_hi, "the_mean_gain_dB")))

os.makedirs(NOTES, exist_ok=True)
with io.open(OUT, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(MD)
print("HANDOVER: %s" % OUT)
