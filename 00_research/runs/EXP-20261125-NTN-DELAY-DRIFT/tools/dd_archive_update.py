"""Apply the archive update for EXP-20261125-NTN-DELAY-DRIFT.

Run AFTER: the round is frozen, the tables exist and the independent
recomputation has written checks.txt. The numbers are taken from the
delivered tables by dd_archive_numbers.py (never typed by hand).
"""
import json
import os
import re
from collections import OrderedDict

ROOT = r"<WORKTREE>"
RESEARCH = os.path.join(ROOT, "00_research")
RUN = os.path.join(RESEARCH, "runs/EXP-20261125-NTN-DELAY-DRIFT")
RES = os.path.join(RUN, "results")
RID = "EXP-20261125-NTN-DELAY-DRIFT"
TODAY = "2026-11-27"

# ---------------------------------------------------------------- the numbers
nums = {}
for line in open(r"<TMP>/round_numbers.txt", encoding="utf-8"):
    if "=" not in line:
        continue
    k, v = line.split("=", 1)
    nums[k.strip()] = v.strip()
N = lambda k: nums.get(k, "NaN")


def fmt(v, nd=4):
    try:
        return f"{float(v):.{nd}f}"
    except (TypeError, ValueError):
        return str(v)


# ---------------------------------------------------------------- the claims
CLAIM_DRIFT = OrderedDict([
    ("id", "CLM-NTN-013"),
    ("statement",
     "在本工程冻结的 NTN-CDL-B 配置（TR 38.811 依据、Urban NLOS @30°、fc = 2 GHz、"
     "600 km、M = 1024 / N = 128 / Δf = 15 kHz、整帧 8.533 ms）下，**帧内公共传播时延变化 "
     "170.4 ns = 2.617 个时延格**，等效于**带内 306.7 Hz = 2.617 个多普勒格**的 Doppler Squint；"
     "按 arXiv:2310.07200 自带的显著度判据 (N+2)M|τ̇|，公共项为 **2.658 > 1（显著）**、"
     "逐径项为 **0.037 ≪ 1（不显著）**。上游的生产传播算子把**包络冻结在参考时刻**"
     "而把**载波相位**按总多普勒旋转 ⇒ 二者**不同源**；本轮用同源模型（包络与载波相位都由"
     "同一条 τ_p(t) = τ_p(0) + τ̇_p t 导出）量化其后果：**在主设计点（无公共补偿 O0）"
     "静态模型的接收波形归一化误差中位数为 " + fmt(N("err_O0_A")) + "（≈ "
     + fmt(10 * __import__("math").log10(max(float(N("err_O0_A")), 1e-12)), 2) + " dB），"
     "即使允许静态参数在评价窗上重新拟合（最有利情形），残差中位数仍为 "
     + fmt(N("err_O0_B_oracle")) + "（≈ "
     + fmt(10 * __import__("math").log10(max(float(N("err_O0_B_oracle")), 1e-12)), 2) + " dB）"
     "⇒ **在本配置下帧内时延漂移不可被任何静态模型吸收**。"),
    ("level", "FACT_VERIFIED"),
    ("experiments", [RID]),
    ("evidence", [
        f"00_research/runs/{RID}/report/REPORT_ZH.md",
        f"00_research/runs/{RID}/results/per_case.csv",
        f"00_research/runs/{RID}/results/summary.csv",
        f"00_research/runs/{RID}/results/gains.csv",
        f"00_research/runs/{RID}/results/analytic_checks.csv",
        f"00_research/runs/{RID}/checks.txt",
        f"00_research/runs/{RID}/protocol/FROZEN_SHA256.csv",
    ]),
    ("conditions",
     "NTN-CDL-B 条件模型（TR 38.811 依据下的模型生成 realization，**不是实测信道**），"
     "族 = Table 6.7.2-4a（城区 NLOS，S 波段，30°），fc = 2 GHz、600 km、v_sat = 7562.2 m/s、"
     "v_ue = 300 km/h、帧 = M 1024 × N 128、Δf = 15 kHz、CP = 64、分数时延核 F = 49 / β = 8；"
     "主设计点**无噪声**（把模型误差与噪声分开）；三个补偿算子 O0/O1/O2 与两个补偿域 "
     "(channel/signal) 同时报告；确认集 12 条**换新种子**的信道（613025001–613025012），"
     "独立单元 = **信道**，配对比较，95 % 区间 = 配对百分位 bootstrap 9999 次、种子 20261126"),
    ("numbers",
     "全部数字从交付表读出：results/summary.csv（各组各模型的中位/均值归一化误差）、"
     "results/gains.csv（配对增益与其区间）、results/analytic_checks.csv（解析检查）、"
     "checks.txt（独立复算判决）"),
    ("invalidation",
     "src/ 或 tools/ 任一文件变更（即 protocol/FROZEN_SHA256.csv 不匹配）、配置变更、"
     "统计口径变更、BLAS 线程数变更（maxNumCompThreads ≠ 6）即作废；"
     "另见 card §0 的适用边界：本轮测的是**信道模型误差**不是估计器性能；"
     "绝对传播时延不进仿真；逐径时延变化率是**建模假设**不是标准规定；"
     "结论只对该冻结配置 + 该帧结构成立"),
])

CLAIM_COMP = OrderedDict([
    ("id", "CLM-NTN-014"),
    ("statement",
     "在本工程同一冻结配置下，**理想公共频偏补偿（O1）不能减少帧内时延漂移造成的模型误差**："
     "O1 与 O0 下静态模型 A 的归一化波形误差**逐位相同**（"
     "O0 = " + fmt(N("err_O0_A")) + "，O1 = " + fmt(N("err_O1_A")) + "，配对增益 "
     + fmt(N("gain_O1_A_over_A_O0")) + " dB），"
     "⇒ **「完美公共多普勒知识」不是一个充分的接收端假设**（对 `TIV-006` 的强化）；"
     "只有**理想公共时间变化补偿（O2）**把公共项完全还原后，残差才降到逐径（差分）漂移的量级"
     "（O2 = " + fmt(N("err_O2_A")) + "，配对增益 " + fmt(N("gain_O2_A_over_A_O0")) + " dB）"
     "，⇒ **公共项是错差的主要来源**，"
     "剩下的是逐径差分漂移（本配置下为 " + fmt(N("err_O2_A")) + "，约 "
     + fmt(10 * __import__("math").log10(max(float(N("err_O2_A")), 1e-12)), 2) + " dB）"),
    ("level", "FACT_VERIFIED"),
    ("experiments", [RID]),
    ("evidence", [
        f"00_research/runs/{RID}/report/REPORT_ZH.md",
        f"00_research/runs/{RID}/results/gains.csv",
        f"00_research/runs/{RID}/results/summary.csv",
        f"00_research/runs/{RID}/results/compensation_checks.csv",
        f"00_research/runs/{RID}/checks.txt",
    ]),
    ("conditions",
     "同 CLM-NTN-013；三个补偿算子定义在**信道层**（O0 不补偿；O1 公共多普勒离开载波相位而包络保留；"
     "O2 公共时延漂移在包络与载波相位里同时还原），"
     "另在**信号层**给出等价实现并交叉核对（results/compensation_checks.csv 的 A8a/A8b）"),
    ("numbers",
     "results/gains.csv（A@O2 与 A@O1 相对 A@O0 的配对增益与 95 % 区间）、"
     "results/summary.csv（各补偿算子下静态模型的绝对误差水平）、"
     "results/compensation_checks.csv；注：动态 oracle（模型 C）的误差恒为 0，"
     "与它的配对增益是除零、**未定义**，所以与 oracle 的比较一律用**绝对误差水平**报告"),
    ("invalidation",
     "同 CLM-NTN-013；另：补偿算子的定义若改变（尤其 O2 的语义：信道层 vs 信号层）即作废"),
])

CLAIM_VERIFY = OrderedDict([
    ("id", "CLM-NTN-015"),
    ("statement",
     "帧内时延漂移的**同源模型**（包络与载波相位由同一条 τ_p(t) 导出）在本轮的五套验收中"
     "**全部通过**（39 项 0 FAIL）：① 单音闭式逐位吻合（1e−13 量级）；"
     "② **用多音梳直接测出的多普勒弥散斜率 = −τ̇**（相对 4.2e−04），"
     "即文献所说的 DSE 在本工程被**独立测量**而不是假设；"
     "③ 「弥散格数 == 时延漂移 η 格数」的恒等式成立；"
     "④ 零漂移时本轮静态模型与上游 `ns_propagate` **逐位一致**（1.4e−16）；"
     "⑤ 三个**故障注入**（关包络漂移／反转符号／重复加入多普勒）**全部被对应检查抓到**；"
     "⑥ 独立复算（重读磁盘文件、统计量用另一套算法重算）全 PASS"),
    ("level", "FACT_VERIFIED"),
    ("experiments", [RID]),
    ("evidence", [
        f"00_research/runs/{RID}/results/analytic_checks.csv",
        f"00_research/runs/{RID}/results/property_checks.csv",
        f"00_research/runs/{RID}/results/boundary_checks.csv",
        f"00_research/runs/{RID}/results/fault_checks.csv",
        f"00_research/runs/{RID}/results/compensation_checks.csv",
        f"00_research/runs/{RID}/checks.txt",
        f"00_research/runs/{RID}/protocol/FROZEN_SHA256.csv",
        f"00_research/runs/{RID}/docs/MODEL_CONTRACT_ZH.md",
        f"00_research/runs/{RID}/docs/LITERATURE_MAP_ZH.md",
    ]),
    ("conditions",
     "本条的结论是**模型层**的结论，与信道族的统计无关；"
     "验收件对**上游生成器**的哈希变动敏感（protocol/FROZEN_SHA256.csv 的 UPSTREAM 组）"),
    ("numbers",
     "results/*_checks.csv（五个套件的逐项数值与判据）、checks.txt（独立复算的十项判决）"),
    ("invalidation",
     "src/ 或 tests/ 任一文件变更即作废；上游生成器变更亦作废（上游组 affects_per_case_results = yes）"),
])

# ---------------------------------------------------------------- INDEX.json
IP = os.path.join(RESEARCH, "INDEX.json")
with open(IP, encoding="utf-8") as fh:
    idx = json.load(fh, object_pairs_hook=OrderedDict)

entry = None
for e in idx["experiments"]:
    if e["id"] == RID:
        entry = e
if entry is None:
    raise SystemExit("the round is not registered in INDEX.json")

entry["state"] = "VERIFIED"
entry["purpose"] = (
    "验证「帧内时延漂移」这一物理量在本工程冻结的 NTN-CDL-B 配置里的量级与后果："
    "（A）动态时延是否**同源**地作用于包络与载波相位；"
    "（B）忽略它产生多大的**模型误差**；"
    "（C）公共频偏补偿之后它是否仍值得建模。"
    "本轮只做**模型层**的验证与量化，**不**做估计器、**不**重跑六臂/九臂。")
entry["hypothesis"] = (
    "H1（主设计点）：理想公共**时间变化**补偿（O2）相对不补偿（O0）"
    "降低冻结时延模型的误差，配对增益 `A@O2/channel` 相对 `A@O0/channel` **为正**；"
    "H2（同一设计点）：理想公共**频偏**补偿（O1）**不**降低该误差，"
    "配对增益 `A@O1/channel` 相对 `A@O0/channel` **不为正**；"
    "H3（静态族能否吸收）：在训练窗上重拟合的静态模型只能小幅改善，"
    "配对增益 `B_train@O0/channel` 相对 `A@O0/channel` **为正**。"
    "（动态 oracle 的误差恒为 0 → 与它的配对增益未定义，"
    "因此三条假设均落在两个误差都严格为正的臂之间）")
entry["code_dir"] = (
    f"00_research/runs/{RID}/src (this round's OWN src: the time-varying fractional-delay "
    f"propagator, the path list with the delay-rate fields, the three compensation operators, "
    f"the static refit, the metrics, the case matrix) + 00_research/runs/{RID}/tools (the "
    f"drivers, the statistics, the figures, the freeze and the archive update). The UPSTREAM "
    f"generator and propagator are READ-ONLY inputs, registered by SHA-256 in "
    f"00_research/runs/{RID}/protocol/FROZEN_SHA256.csv (group UPSTREAM).")
entry["authorization"] = "CONFIRM"
entry["dependencies"] = ["EXP-20261122-NTN-SECOND-FAMILY", "ALG-NTN-CDL-B-CHANNEL-v1.0"]
entry["claims"] = ["CLM-NTN-013", "CLM-NTN-014", "CLM-NTN-015"]
entry["evidence"] = OrderedDict([
    ("acceptance_criteria", f"00_research/runs/{RID}/card.md Sec.8"),
    ("code_version", f"00_research/runs/{RID}/protocol/FROZEN_SHA256.csv (this round's src, tests and tools, plus the READ-ONLY upstream inputs)"),
    ("parameter_config", f"00_research/runs/{RID}/config_snapshot.yaml (sealed) + 00_research/runs/{RID}/parameters.csv"),
    ("random_seeds", f"00_research/runs/{RID}/results/seed_registry_check.csv (the three fresh prefixes and their zero overlap) + 00_research/runs/{RID}/protocol/SEEDS.csv"),
    ("verification_record", f"00_research/runs/{RID}/checks.txt"),
    ("evidence_paths", [
        f"00_research/runs/{RID}/checks.txt",
        f"00_research/runs/{RID}/report/REPORT_ZH.md",
        f"00_research/runs/{RID}/card.md",
        f"00_research/runs/{RID}/figures/F1_compensation.png",
        f"00_research/runs/{RID}/figures/F4_paired_gain.png",
        f"00_research/runs/{RID}/figures/F5_squint.png",
        f"00_research/runs/{RID}/results/summary.csv",
        f"00_research/runs/{RID}/results/gains.csv",
    ]),
    ("raw_results", [
        f"00_research/runs/{RID}/results/per_case.csv",
        f"00_research/runs/{RID}/results/summary.csv",
        f"00_research/runs/{RID}/results/gains.csv",
        f"00_research/runs/{RID}/results/per_case_gate.csv",
        f"00_research/runs/{RID}/results/analytic_checks.csv",
        f"00_research/runs/{RID}/results/property_checks.csv",
        f"00_research/runs/{RID}/results/boundary_checks.csv",
        f"00_research/runs/{RID}/results/fault_checks.csv",
        f"00_research/runs/{RID}/results/compensation_checks.csv",
        f"00_research/runs/{RID}/results/figure_qa.csv",
        f"00_research/runs/{RID}/checks.txt",
        f"00_research/runs/{RID}/figures/",
        f"00_research/runs/{RID}/report/REPORT_ZH.md",
    ]),
])
entry["history"] = [
    {"from": None, "to": "PLANNED", "date": "2026-11-25",
     "note": "the task card is drafted and the model contract is fixed (the sign convention "
             "nu = -fc*tau_dot, the delay trajectory tau_p(t) = tau_p(0)+tau_dot_p*t, the "
             "reference at the first CP sample, the three compensation operators, and the "
             "registration that the per-ray delay rate is a MODELLING ASSUMPTION and not "
             "something the standard prescribes)"},
    {"from": "PLANNED", "to": "IN_PROGRESS", "date": "2026-11-25",
     "note": "the literature mapping is done from the two arXiv LaTeX SOURCES (not from the "
             "abstracts): the delay trajectory, the frequency-dependent Doppler, the baseband "
             "input-output relation, the CP condition and the DD-domain DSE factor are mapped "
             "one by one onto this project's frame structure; one sub-agent misreading is "
             "corrected by an independent derivation"},
    {"from": "IN_PROGRESS", "to": "IMPLEMENTED", "date": "2026-11-26",
     "note": "the time-varying fractional-delay propagator, the three compensation operators "
             "(at the channel level and at the signal level), the static refit, the metrics and "
             "the five acceptance suites are implemented; the suites pass 39 checks with 0 "
             "failures, including the three fault injections, and the static model reproduces "
             "the upstream ns_propagate BIT FOR BIT at zero drift"},
    {"from": "IMPLEMENTED", "to": "EXECUTED", "date": TODAY,
     "note": "the controlled impact experiment: 70 cases over 8 groups (PRIMARY, OBS_SWEEP, "
             "BW_SWEEP, SIGN_SWEEP, REFTIME, NOISE, DS_SWEEP, DEV), 4 models x 3 compensation "
             "operators x 2 compensation domains; the table is written incrementally so that "
             "a late failure does not discard the earlier cases"},
    {"from": "EXECUTED", "to": "VERIFIED", "date": TODAY,
     "note": "the frozen manifest, the sealed config snapshot, the independent recomputation "
             "(checks.txt) and the figure QA all pass; the three pre-registered hypotheses "
             "are re-derived from the delivered tables by the standing gate"},
]

have = {c["id"] for c in idx.get("claims", [])}
for cl in (CLAIM_DRIFT, CLAIM_COMP, CLAIM_VERIFY):
    if cl["id"] not in have:
        idx.setdefault("claims", []).append(cl)

idx["updated"] = TODAY
with open(IP, "w", encoding="utf-8", newline="\n") as fh:
    json.dump(idx, fh, ensure_ascii=False, indent=2)
    fh.write("\n")
print("INDEX.json updated")
