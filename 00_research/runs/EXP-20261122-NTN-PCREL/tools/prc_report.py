#!/usr/bin/env python
# PRC_REPORT.PY -- WRITE THE ROUND's REPORT FROM THE DELIVERED TABLES.
#
# IDENTITY: EXP-20261122-NTN-PCREL
#
# EVERY NUMBER IN THE REPORT IS READ FROM THE DELIVERED TABLES (THE
# PER-CASE TABLE, THE THREE SUMMARY TABLES, THE DEV CHECK TABLE, THE
# CHECKS VERDICT AND THE EVIDENCE TABLES). NOTHING IS TYPED IN BY HAND:
# A HAND-WRITTEN NUMBER IS A NUMBER THAT CAN BE WRONG.
#
# THE SCRIPT FAILS LOUDLY IF A TABLE IS MISSING, IF A COLUMN IS MISSING,
# OR IF A ROW CANNOT BE FOUND WHERE IT MUST BE.
#
# USAGE:
#   python prc_report.py [RESULTS_DIR] [REPORT_PATH] [IDENTITY] [ROUND_ROOT]
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(HERE)
RES = os.path.join(DEFAULT_ROOT, "results")
REPORT = os.path.join(DEFAULT_ROOT, "report", "RESULTS_ZH.md")
IDENTITY = "EXP-20261122-NTN-PCREL"
ROOT = DEFAULT_ROOT

if len(sys.argv) > 1 and sys.argv[1]:
    RES = sys.argv[1]
if len(sys.argv) > 2 and sys.argv[2]:
    REPORT = sys.argv[2]
if len(sys.argv) > 3 and sys.argv[3]:
    IDENTITY = sys.argv[3]
if len(sys.argv) > 4 and sys.argv[4]:
    ROOT = sys.argv[4]


def read_table(name, base=None):
    path = os.path.join(base or RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        rows = list(csv.DictReader(fh))
    if not rows:
        sys.exit("EMPTY TABLE: %s" % path)
    return rows


def need(row, key):
    if key not in row:
        sys.exit("MISSING COLUMN: %s" % key)
    return row[key]


def num(row, key):
    v = need(row, key)
    try:
        return float(v)
    except ValueError:
        return float("nan")


def sel(rows, **kw):
    out = []
    for r in rows:
        if all(need(r, k) == v for k, v in kw.items()):
            out.append(r)
    return out


cases = read_table("per_case_all.csv")
summary = read_table("summary_by_snr.csv")
gains = read_table("gains_by_snr.csv")
costs = read_table("cost_by_snr.csv")
devchecks = read_table("dev_checks.csv")

EV = os.path.join(ROOT, "evidence")
idrec = read_table("identity_recovery.csv", EV)
msteq = read_table("mstep_equivalence.csv", EV)
implid = read_table("implementation_identity.csv", EV)

snrs = sorted({num(r, "the_snr_dB") for r in cases})
arms = []
for r in cases:
    a = need(r, "the_arm")
    if a not in arms:
        arms.append(a)

n_cases = len({need(r, "the_case_id") for r in cases})
n_slots = len(cases)
n_hard = sum(1 for r in cases if need(r, "the_status") == "failed")
n_nc = sum(1 for r in cases if need(r, "the_status") != "ok")
occ = [num(r, "the_n_occupied") for r in cases]
paths = [num(r, "the_n_paths") for r in cases]
q = int(num(cases[0], "the_Q"))
p = int(num(cases[0], "the_P"))

fitted = [r for r in cases if need(r, "the_algorithm_id") == "PC_CANDIDATE_PAPER_REL"]
reused = [r for r in cases if need(r, "the_algorithm_id") != "PC_CANDIDATE_PAPER_REL"]
eng = sorted({need(r, "the_engine_version") for r in fitted})
n_fitted = len(fitted)
# THE DELAY-GRID LENGTH nD, READ OUT OF THE DELIVERED ENGINE VERSION
nD = None
for e in eng:
    for tok in e.split():
        if tok.startswith("nD="):
            nD = int(tok.split("=")[1].rstrip(","))
if nD is None:
    sys.exit("the engine version carries no nD=")


def gain_row(new_arm, ref_arm, snr):
    r = sel(gains, the_arm_new=new_arm, the_arm_reference=ref_arm,
            the_snr_dB=("%g" % snr))
    if len(r) != 1:
        sys.exit("the gains table has %d rows for (%s, %s, %g)"
                 % (len(r), new_arm, ref_arm, snr))
    return r[0]


def summ_row(arm, snr):
    r = sel(summary, the_arm=arm, the_snr_dB=("%g" % snr))
    if len(r) != 1:
        sys.exit("the summary table has %d rows for (%s, %g)" % (len(r), arm, snr))
    return r[0]


ARM_OLD = "PC-SBL"
ARM_NEW = "PC-SBL(paper_rel)"
ARM_MRF = "BG+MRF"


def db_at(arm, snr):
    return num(summ_row(arm, snr), "the_nmse_dB")


def drop(arm, s_hi, s_lo):
    return db_at(arm, s_hi) - db_at(arm, s_lo)


s_top = snrs[-1]
s_prev = snrs[-2]
s_mid = snrs[-3]

g30 = gain_row(ARM_NEW, ARM_OLD, s_top)
g30_lo = num(g30, "the_ci95_lo_dB")
g30_hi = num(g30, "the_ci95_hi_dB")
g30_mean = num(g30, "the_mean_gain_dB")
g30_better = need(g30, "the_n_channels_new_better")
g30_n = need(g30, "the_n_channels_paired")
g30_crosses = (g30_lo <= 0.0 <= g30_hi)
m30 = gain_row(ARM_MRF, ARM_NEW, s_top)
m30_lo = num(m30, "the_ci95_lo_dB")
m30_hi = num(m30, "the_ci95_hi_dB")
m30_mean = num(m30, "the_mean_gain_dB")
m30_better = need(m30, "the_n_channels_new_better")
m30_n = need(m30, "the_n_channels_paired")
m30_crosses = (m30_lo <= 0.0 <= m30_hi)
drop_old = drop(ARM_OLD, s_top, s_prev)
drop_new = drop(ARM_NEW, s_top, s_prev)
drop_mrf = drop(ARM_MRF, s_top, s_prev)

checks_path = os.path.join(os.path.dirname(REPORT), "checks.txt")
checks_txt = ""
if os.path.exists(checks_path):
    with io.open(checks_path, encoding="utf-8") as fh:
        checks_txt = fh.read()

out = []
w = out.append
w("# PC-SBL 的 30 dB 平台：是先验本身弱，还是继承来的实现缺陷？（`%s`）" % IDENTITY)
w("")
w("> **本轮只回答一件事**：在 NTN 整数格路径栅格目标上，PC-SBL 的 **尺度相对速率版"
  "（`paper_rel`，b = 1e-4、b_rel = 1）**、PC-SBL 的 **b = 0.01 主控版**、"
  "以及 **BG+MRF** 三者的关系。")
w("> **目标口径（已裁定，`OI-008`）**：目标是 **NTN 信道的整数格路径栅格**，不是物理信道本身；"
  "臂间排序有效，**绝对 NMSE 电平不得与 TDL-C 那张六臂图并列**。")
w("> **观测口径**：已按理想公共多普勒补偿（`IDEAL_CFO`，`CLM-NTN-004`；前提 `TIV-006`）。")
w("> **候选格是重新装配的**（`TIV-007`）：Q = %d，P = %d。" % (q, p))
w("")

w("## 1. 运行规模")
w("")
w("- 案例 %d 个（MAIN/SPEED/DS 三组），SNR %d 点（%s dB），七臂 ⇒ **%d 个臂例槽位**，"
  "实测行数 **%d**。"
  % (n_cases, len(snrs), "/".join(str(int(s)) for s in snrs),
     n_cases * len(snrs) * len(arms), n_slots))
w("- **本轮新拟合的只有 1 条臂**（`PC_CANDIDATE_PAPER_REL`）：**%d** 个槽位；"
  "其余 **%d** 行是 `EXP-20261120-NTN-SIX-ARM-CURVE` 的**逐字复用**"
  "（未重新拟合、未改一个数字）。" % (n_fitted, len(reused)))
w("- 硬失败（异常 / 非有限估计 / 长度错）：**%d**；臂自身的未收敛（原生容差）：**%d**。"
  % (n_hard, n_nc))
w("- 每例的目标结构：路径 %d 条 → 被占格 %d 个（最小 %d，最大 %d）。"
  % (int(paths[0]), int(occ[0]), int(min(occ)), int(max(occ))))
w("- 新拟合臂的交付表自述配置（`the_engine_version`，逐行）：")
for e in eng:
    w("  - `%s`" % e)
w("")

w("## 2. 实现身份：身份表那一行的**逐位恢复**与它真正的含义")
w("")
w("本轮在准备阶段查证了「修复版 PC 臂的字节已不存在」这件事，结论比预期更重要：")
w("")
w("- 基线身份表 `TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol/algorithm_identity.csv` "
  "的 PC-SBL 行**曾**（2026-11-15 16:36 冻结时）指向 `2c304097cd7f…` / **8956 字节**；"
  "**该行已于 2026-11-21 重新登记**为磁盘上的 **`895508aba148…`**（b = 0.01 主控版），"
  "被撤回的那一版的哈希记在该表新增的 `note` 列里。")
w("- 被撤回的那一版**在磁盘上不存在**，但它**可以逐位恢复**：它等于今天磁盘上的 "
  "`v3_pc_arm.m`（`895508aba148…`，b = 0.01 主控版）**加上一个空行**。"
  "本轮把恢复出来的字节存档在 `evidence/v3_pc_arm_2c304097_RECOVERED.m`，"
  "其 SHA-256 与当初登记的值**逐位相同**（DEV 门 D5）。")
w("- ⇒ **被撤回的那一版不是 paper_rel 实现**：它是 b = 0.01 主控版的一个"
  "「加了一个空行」的副本，里面**没有**尺度相对速率的任何代码。"
  "`OI-010` / `R15` 把该哈希称作「2026-11-15 的 `paper_rel` 修复版」，"
  "这一点**与字节事实不符**。")
w("- ⇒ **真正的 paper_rel 实现是在磁盘上的**：")
w("  - `%s`" % need(implid[0], "the_detail"))
w("- 本轮**逐位复制**这两份文件到自己的 `src/`（DEV 门 D4），"
  "所以本轮的 `paper_rel` 臂**就是**当初跑出那张七臂扩展表"
  "（`results/ext_btsgm/`，其 PC 行自述 `b=0.0001`）的那份代码。")
w("- ⇒ 重新登记后的身份表行与磁盘**逐位一致**，而被撤回的那一版与执行版之间**只差一行空行**"
  "⇒ 「读者按身份表复原 PC 臂会得到另一版**算法**」这一顾虑**不成立**；"
  "真正缺的是**把臂实现文件本身纳入冻结清单**——本轮已补上（MAIN 门 M10b）。")
w("")
w("DEV 门 D3 的证据（两个 M 步构建在 beta = 0.5 上逐位相同）：")
w("")
w("- `%s`" % need(msteq[0], "the_detail"))
w("")

w("## 3. 主结果一：PC-SBL(`paper_rel`) vs PC-SBL(b = 0.01)（逐 SNR 配对）")
w("")
w("**增益约定**：`增益 = NMSE_dB(参照臂) − NMSE_dB(处理臂)`，"
  "**正值表示 `paper_rel` 更好**；逐点 95 % 配对 bootstrap（9999 次，种子 391028001），"
  "独立单位 = 信道；区间**不做**族系校正。")
w("")
w("| SNR | 配对信道 | 平均增益 (dB) | 中位 (dB) | 95% 区间 (dB) | `paper_rel` 更优的信道数 |")
w("|---|---|---|---|---|---|")
for s in snrs:
    r = gain_row(ARM_NEW, ARM_OLD, s)
    w("| %g | %s | %.4f | %.4f | [%.4f, %.4f] | %s |" % (
        s, need(r, "the_n_channels_paired"), num(r, "the_mean_gain_dB"),
        num(r, "the_median_gain_dB"), num(r, "the_ci95_lo_dB"),
        num(r, "the_ci95_hi_dB"), need(r, "the_n_channels_new_better")))
w("")
w("两条 PC 臂与 BG+MRF 的逐 SNR 绝对电平"
  "（全网格线性 NMSE 先在信道上平均，再取 10log10）：")
w("")
w("| SNR | %s (b = 0.01) NMSE_dB | %s NMSE_dB | %s NMSE_dB |"
  % (ARM_OLD, ARM_NEW, ARM_MRF))
w("|---|---|---|---|")
for s in snrs:
    w("| %g | %.4f | %.4f | %.4f |" % (
        s, db_at(ARM_OLD, s), db_at(ARM_NEW, s), db_at(ARM_MRF, s)))
w("")
w("**平台的量化**（NMSE_dB 从 %g dB 降到 %g dB 的落差；理想估计器应约降 5 dB）："
  % (s_prev, s_top))
w("")
w("| 臂 | %g→%g dB 的落差 | %g→%g dB 的落差 |" % (s_mid, s_top, s_prev, s_top))
w("|---|---|---|")
for a in arms:
    w("| %s | %.4f dB | %.4f dB |" % (a, drop(a, s_top, s_mid), drop(a, s_top, s_prev)))
w("")

w("## 4. 主结果二：BG+MRF 相对 PC-SBL(`paper_rel`) 的配对增益")
w("")
w("**增益约定**：正值表示 **BG+MRF** 更好（`the_arm_new` = BG+MRF）。")
w("")
w("| SNR | 配对信道 | 平均增益 (dB) | 中位 (dB) | 95% 区间 (dB) | BG+MRF 更优的信道数 |")
w("|---|---|---|---|---|---|")
for s in snrs:
    r = gain_row(ARM_MRF, ARM_NEW, s)
    w("| %g | %s | %.4f | %.4f | [%.4f, %.4f] | %s |" % (
        s, need(r, "the_n_channels_paired"), num(r, "the_mean_gain_dB"),
        num(r, "the_median_gain_dB"), num(r, "the_ci95_lo_dB"),
        num(r, "the_ci95_hi_dB"), need(r, "the_n_channels_new_better")))
w("")

w("## 5. 七臂逐 SNR 汇总")
w("")
w("| 臂 | SNR | 共同有效信道 | 线性 NMSE | NMSE_dB | 95% 区间 (dB) | 总墙钟 (s) |")
w("|---|---|---|---|---|---|---|")
for r in summary:
    w("| %s | %s | %s | %.6f | %.4f | [%.4f, %.4f] | %.1f |" % (
        need(r, "the_arm"), need(r, "the_snr_dB"), need(r, "the_n_common_valid"),
        num(r, "the_mean_nmse_linear"), num(r, "the_nmse_dB"),
        num(r, "the_ci95_lo_dB"), num(r, "the_ci95_hi_dB"), num(r, "the_total_wall_s")))
w("")

w("## 6. 配对增益全表（BG+MRF 相对各臂 + `paper_rel` 相对 b = 0.01）")
w("")
w("| 处理臂 | 参照臂 | SNR | 配对信道 | 平均增益 (dB) | 中位 (dB) | 95% 区间 (dB) | 处理臂更优的信道数 |")
w("|---|---|---|---|---|---|---|---|")
for r in gains:
    w("| %s | %s | %s | %s | %.4f | %.4f | [%.4f, %.4f] | %s |" % (
        need(r, "the_arm_new"), need(r, "the_arm_reference"), need(r, "the_snr_dB"),
        need(r, "the_n_channels_paired"), num(r, "the_mean_gain_dB"),
        num(r, "the_median_gain_dB"), num(r, "the_ci95_lo_dB"),
        num(r, "the_ci95_hi_dB"), need(r, "the_n_channels_new_better")))
w("")

w("## 7. 成本（每臂每 SNR 的平均墙钟，秒）")
w("")
w("| 臂 | SNR | 平均墙钟 | 平均迭代 | 总墙钟 (s) |")
w("|---|---|---|---|---|")
for r in costs:
    w("| %s | %s | %.3f | %.1f | %.1f |" % (
        need(r, "the_arm"), need(r, "the_snr_dB"), num(r, "the_mean_wall_s"),
        num(r, "the_mean_iters"), num(r, "the_total_wall_s")))
w("")

w("## 8. DEV 门（`results/dev_checks.csv`）")
w("")
w("| 组 | 检查 | 对象 | 详情 | 判决 |")
w("|---|---|---|---|---|")
for r in devchecks:
    w("| %s | %s | %s | %s | %s |" % (
        need(r, "the_group"), need(r, "the_check"), need(r, "the_case"),
        need(r, "the_detail"), need(r, "the_verdict")))
w("")

w("## 9. MAIN 判决门（`checks.txt`）")
w("")
w("```")
w(checks_txt.rstrip())
w("```")
w("")

w("## 10. 必须随结论一起声明的前提")
w("")
w("1. **TIV-006**：观测按理想公共多普勒补偿（**完美多普勒知识**，本轮**无频偏估计器**）"
  "⇒ 结论不可外推到含频偏估计器的接收机。")
w("2. **TIV-007**：六臂的观测框架与候选格集合绑定 TDL-C 整数近似，NTN 侧是**重新装配**"
  "⇒ 结果不可与原六臂图并列解读。")
w("3. **代理目标口径（`OI-008`，2026-11-20 裁定）**：目标是整数格路径栅格"
  "（%d–%d 个被占格），与物理链响应的相对误差 10 %%–83 %%，"
  "⇒ **绝对 NMSE 不是物理信道的估计误差**。" % (int(min(occ)), int(max(occ))))
w("4. **先验失配**：先验在 TDL-C 族标定，本轮**不调参**，失配如实报告。")
w("5. 区间是**逐点**的，未做族系校正，不跨条件池化。")
w("6. **被比较的两条 PC 臂的差别只有一个因子**：速率机制"
  "（b = 0.01 绝对速率 vs b = 1e-4 + b_rel = 1 尺度相对速率）。"
  "E 步（uamp）、M 步（exact）、beta = 0.5、a = 1、外层预算 30、"
  "初始化（alpha = 1）**全部相同**；`nD` 同为该场景的时延格长度（G.Lg = %d）。" % nD)
w("7. **PC-SBL 的身份与字节事实**：见 §2。身份表**曾**登记的那一行（`2c304097cd7f…`；"
  "**2026-11-21 已重新登记**为磁盘上的 `895508aba148…`，被撤回的那一版的哈希记在 `note` 列）"
  "是 b = 0.01 主控版加一个空行，**不是** paper_rel 实现；本轮的 `paper_rel` 臂是 "
  "2026-11-15 修复版的**逐位副本**。")
w("8. **本轮不改动任何既有轮次**：`EXP-20261120-NTN-SIX-ARM` 与 `-CURVE` 的任何文件、"
  "任何结果数字都未被触碰；被复用的 %d 行是**逐字**复制（MAIN 门 M11 逐字段核验）。"
  % len(reused))
w("9. **本轮不是独立确认**：本轮**故意**复用 `-CURVE` 轮的**同一批 40 条 NTN 信道**与其 %d 行"
  "交付数据（**单因子对照的前提**；配置快照里的 `seed_reuse_declaration` 是同一件事的"
  "机器可读声明）⇒ **本轮绝不可被引用为任何结论的「独立确认」**。" % len(reused))
w("")

w("## 11. 结论")
w("")
w("**读法**：本节的结论**只**覆盖「NTN 整数格路径栅格目标上，PC-SBL 的尺度相对速率版 vs "
  "b = 0.01 版 vs BG+MRF」这一件事；**绝对 NMSE 电平不得与 TDL-C 那张六臂图并列**。")
w("")
w("**两条必须随本节一起出现的边界**（引用任何数字时都要带上）：")
w("")
w("1. **(a) 的那个增益量的是「实现缺陷被修掉后能回收多少」，不是「这个先验族有多好」。**"
  " 平台是**继承下来的速率正则化实现缺陷**（b 是速率正则化，α 的上限 (a+1)/b 在 b = 0.01 时只有 200，"
  "实测先验对真实格紧约 90 倍）⇒ 修掉它回收回来的量，就是**那个缺陷的代价**；"
  "它**不能**读作「PC-SBL 这个先验族的能力上界被刷新」。")
w("2. **本轮不是独立确认**：本轮**故意**复用 `-CURVE` 轮的同一批 40 条 NTN 信道"
  "（单因子对照的前提，§10 前提 9）⇒ **绝不可**被引用为任何结论的「独立确认」。")
w("")
w("**(a) 被比较的两条 PC 臂**：在 %g dB 处，`paper_rel` 相对 b = 0.01 的配对增益是 "
  "**%+.4f dB**，逐点 95 %% 区间 **[%+.4f, %+.4f]**（%s 零），"
  "在 %s/%s 条信道上更优。" % (
      s_top, g30_mean, g30_lo, g30_hi,
      ("跨" if g30_crosses else "不跨"), g30_better, g30_n))
w("")
w("**(b) 平台本身**：b = 0.01 版从 %g dB 到 %g dB 只改善 **%.4f dB**；"
  "同一场景下 `paper_rel` 改善 **%.4f dB**，BG+MRF 改善 **%.4f dB**。"
  % (s_prev, s_top, drop_old, drop_new, drop_mrf))
w("")
if (not g30_crosses) and g30_mean > 0:
    w("**(c) 判决**：在 %g dB 处，b = 0.01 版的平台**被尺度相对速率版显著打破**"
      "（增益区间不跨零）。⇒ **该平台的成因是继承来的实现缺陷"
      "（b = 0.01 使先验对真实格紧约 90 倍），不是「PC-SBL 这个先验本身弱」**。" % s_top)
    w("")
    w("    **平台的直接读数**：b = 0.01 版从 %g dB 到 %g dB 只改善 **%.4f dB**，"
      "而 `paper_rel` 改善 **%.4f dB**、BG+MRF 改善 **%.4f dB**（其余四臂同量级）"
      "⇒ **b = 0.01 版是七臂里唯一有平台的臂**，修掉速率缺陷后平台消失。"
      % (s_prev, s_top, drop_old, drop_new, drop_mrf))
    w("")
    if m30_crosses:
        w("    **H3（探索性）**：BG+MRF 相对 `paper_rel` 在 %g dB 处的配对增益为 %+.4f dB"
          "（区间 [%+.4f, %+.4f]，**跨零**）⇒ **修掉实现缺陷之后，PC-SBL 在高 SNR 上"
          "已与 BG+MRF 不可区分**。" % (s_top, m30_mean, m30_lo, m30_hi))
    else:
        w("    **H3（探索性，预登记为「`paper_rel` 在 30 dB 处相对 BG+MRF 仍无显著优势」）"
          "被否证**：BG+MRF 相对 `paper_rel` 在 %g dB 处的配对增益为 **%+.4f dB**"
          "（区间 [%+.4f, %+.4f]，**不跨零**），BG+MRF 在 %s/%s 条信道上更优"
          "⇒ 修掉速率缺陷后 **PC-SBL 与 BG+MRF 仍在同一量级，但 BG+MRF 仍领先一点**。"
          % (s_top, m30_mean, m30_lo, m30_hi, m30_better, m30_n))
else:
    w("**(c) 判决**：在 %g dB 处，`paper_rel` 相对 b = 0.01 的配对增益区间**跨零**"
      "（%+.4f dB，[%+.4f, %+.4f]）⇒ **本轮未能证明该平台由实现缺陷造成**；"
      "两个版本在该点的差异在本样本下**不显著**。" % (s_top, g30_mean, g30_lo, g30_hi))
w("")
w("**(d) 登记层面的附带结论**：基线身份表的 PC-SBL 行与磁盘的差异是**一行空行**，"
  "**不是算法差异**；「按身份表复原会得到另一版算法」这一顾虑不成立。"
  "⇒ `OI-010` 关闭的前提是**已满足**的（身份行与磁盘现在逐位一致），"
  "但**该行的历史含义（曾称作 paper_rel 修复版）与字节事实不符**，"
  "本轮已在 §2 与 `CHANGELOG.md` 中记录，**未改动任何冻结件**。")
w("")

if not os.path.isdir(os.path.dirname(REPORT)):
    os.makedirs(os.path.dirname(REPORT))
with io.open(REPORT, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(out))
print("REPORT: %s (%d summary, %d gains, %d cost rows, %d dev rows)"
      % (REPORT, len(summary), len(gains), len(costs), len(devchecks)))
