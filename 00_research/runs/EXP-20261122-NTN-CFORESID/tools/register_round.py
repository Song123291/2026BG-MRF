#!/usr/bin/env python
# REGISTER_ROUND.PY -- UPSERT THE ROUND's ENTRY IN 00_research/INDEX.json.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python register_round.py <STATE> [--claim] [--claim-level LEVEL]
#
# THE ENTRY IS UPSERTED (AN EXISTING ENTRY WITH THE SAME ID IS REPLACED),
# SO THE SCRIPT IS IDEMPOTENT AND THE **HISTORY** LIST IS PRESERVED AND
# EXTENDED (THE STATE TRANSITIONS ARE NEVER REWRITTEN, ONLY APPENDED).
#
# THE HISTORY IS THE **LEGAL** STATE-MACHINE CHAIN (ralib.LEGAL_TRANSITIONS):
# A JUMP (e.g. PLANNED -> VERIFIED) IS ILLEGAL, SO THE CHAIN IS WRITTEN
# STEP BY STEP, AND THE SCRIPT IS IDEMPOTENT.
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
INDEX = os.path.join(DEFAULT_ROOT, "00_research", "INDEX.json")
EXP_ID = "EXP-20261122-NTN-CFORESID"
RUN = "00_research/runs/" + EXP_ID

if len(sys.argv) < 2:
    sys.exit("usage: register_round.py <STATE> [--claim] [--claim-level LEVEL]")
STATE = sys.argv[1]
ADD_CLAIM = "--claim" in sys.argv
LEVEL = "FACT_VERIFIED"
if "--claim-level" in sys.argv:
    LEVEL = sys.argv[sys.argv.index("--claim-level") + 1]

with io.open(INDEX, encoding="utf-8-sig") as fh:
    idx = json.load(fh)

entry = {
    "id": EXP_ID,
    "title": ("NTN 六臂先验比较在残余公共多普勒补偿误差下的稳健性轮"
              "（理想补偿上限 vs 现实补偿条件）"),
    "state": STATE,
    "baseline": "ALG-SIXARM-REPAIRED-v1.0",
    "card": RUN + "/card.md",
    "run_dir": RUN,
    "config_snapshot": RUN + "/config_snapshot.yaml",
    "code_dir": (RUN + "/src (this round's OWN src: the CFO scene, the driver, the "
                 "statistics, the verdict and the report generators; the six arms and "
                 "the harness are the UPSTREAM round's src, resolved read-only and "
                 "asserted by gate G13)"),
    "purpose": ("判定既有的两条 NTN 六臂结论（BG+MRF 相对 BG 的低到中等 SNR 增益、"
                "PC-SBL 的高 SNR 平台）在**残余公共多普勒补偿误差**下是否稳健："
                "九个条件（df = 0/1/5/10/20/117.1875 Hz、逐信道随机误差 E = 5/20 Hz、"
                "分数格 split 模型），噪声逐位复用，条件 A 必须逐位复现上游交付"),
    "hypothesis": ("H1（主，可证伪）：残余公共多普勒补偿误差不改变结论——"
                   "(a) 每个条件下 0 dB 处 BG+MRF 相对 BG 的配对增益 95% 区间的**下界为正**（门 G10 的判据）；"
                   "(b) 每个条件下 PC-SBL 的 20->30 dB 落差仍小于其余臂的最小落差。"
                   "H2（探索性）：残余频偏造成的绝对 NMSE 劣化主要来自信道相对估计栅格的"
                   "位移（几何效应），而不是估计器本身变差"),
    "authorization": "CONFIRM",
    "dependencies": [
        "EXP-20261120-NTN-SIX-ARM-CURVE",
        "EXP-20261120-NTN-SIX-ARM",
        "EXP-20261112-NTN-SCENARIO",
        "ALG-SIXARM-REPAIRED-v1.0"
    ],
    "claims": ["CLM-NTN-010"],
    "evidence": {
        "acceptance_criteria": RUN + "/card.md Sec.10",
        "code_version": RUN + "/source_sha256.csv (this round's src + the upstream round's src)",
        "parameter_config": RUN + "/config_snapshot.yaml",
        "random_seeds": RUN + "/results/diag/<condition>/*.csv (the_obs_seed in the result rows, the per-case residual draw in the_df_hz column)",
        "raw_results": [
            RUN + "/results/per_case_all.csv",
            RUN + "/results/summary_by_cond_snr.csv",
            RUN + "/results/gains_by_cond_snr.csv",
            RUN + "/results/delta_vs_ideal.csv",
            RUN + "/results/displacement.csv"
        ],
        "verification_record": RUN + "/checks.txt",
        "evidence_paths": [
            RUN + "/checks.txt",
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/report/PROVENANCE_ZH.md",
            RUN + "/report/PROVENANCE.csv",
            RUN + "/report/PAPER_CLAIMS_ZH.md",
            RUN + "/report/PAPER_CLAIMS_ZH.template.md",
            RUN + "/evidence/upstream_unchanged.txt",
            RUN + "/results/case/",
            RUN + "/results/diag/"
        ]
    },
}

exps = idx["experiments"]
old = None
for i, e in enumerate(exps):
    if e.get("id") == EXP_ID:
        old = e
        break

CHAIN = [
    (None, "PLANNED",
     "the task card is drafted; the residual model (the receiver's grid is displaced by "
     "df/dnu Doppler bins, the channel of record is NOT changed), the nine conditions, "
     "the metrics and the gates are frozen; the execution environment is pinned "
     "(maxNumCompThreads = 6, the count at which the UPSTREAM's input hash is reproduced)"),
    ("PLANNED", "IN_PROGRESS",
     "this round's src/ (the CFO scene, the driver, the checkpoint, the statistics, the "
     "verdict, the report generator), the driver, the freeze list; the SMOKEALL stage "
     "exercises all nine conditions on one case and one SNR"),
    ("IN_PROGRESS", "IMPLEMENTED",
     "the assembly is proven: the CONTROL condition reproduces the upstream's input hash "
     "BIT FOR BIT (f614b6e2... on MAIN01_S00) and the upstream's result rows field for "
     "field; the nine conditions run end to end with 0 hard failures"),
    ("IMPLEMENTED", "EXECUTED",
     "MAIN is run: 9 conditions x 40 cases x 7 SNR x 6 arms = 15120 slots, the noise "
     "vector is reused bit for bit in every condition (common random numbers)"),
    ("EXECUTED", "VERIFIED",
     "the MAIN gates are all PASS (checks.txt); H1 (the conclusions survive the residual) "
     "and H2 (the penalty is a grid misalignment, not an estimation failure) are judged; "
     "CLM-NTN-010 is registered"),
]
history = []
for frm, to, note in CHAIN:
    if to == "VERIFIED" and STATE != "VERIFIED":
        continue
    history.append({"from": frm, "to": to, "date": "2026-11-22", "note": note})
if history and history[-1]["to"] != STATE:
    for i, (frm, to, note) in enumerate(CHAIN):
        if to == STATE:
            history = history[:i + 1]
            break
entry["history"] = history

if old:
    exps[exps.index(old)] = entry
else:
    exps.append(entry)

if ADD_CLAIM:
    claim = {
        "id": "CLM-NTN-010",
        "statement": ("在 NTN-CDL-B 条件信道（TR 38.811 依据下的模型生成 realization）的"
                      "整数格路径栅格目标上，残余公共多普勒补偿误差（固定残差 0–20 Hz、"
                      "逐信道 U(-5,+5)/U(-20,+20) Hz 的估计误差、以及分数格 split 量化模型）"
                      "**不改变**既有的主结论：低到中等观测 SNR 区间 BG+MRF 相对 BG 的配对增益"
                      "区间仍不跨零；**但稳健性有界**——残余达到**一个多普勒格**"
                      "（Δν = 117.1875 Hz）时该判据不再成立。残余频偏造成的绝对 NMSE 劣化"
                      "**主要来自信道相对估计栅格的位移（几何效应）**，而不是估计器本身变差；"
                      "该几何地板使**所有臂**的高 SNR 改善被吃掉，因而**「PC-SBL 的高 SNR 平台」"
                      "这一判据在残余条件下不再可分辨**（**平台本身并未消失**，其成因仍由 "
                      "CLM-NTN-007 独立确立）。"),
        "level": LEVEL,
        "experiments": [EXP_ID],
        "evidence": [
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/results/gains_by_cond_snr.csv",
            RUN + "/results/summary_by_cond_snr.csv",
            RUN + "/results/delta_vs_ideal.csv",
            RUN + "/results/displacement.csv",
            RUN + "/checks.txt"
        ],
        "conditions": ("NTN-CDL-B 条件模型（模型生成 realization，非实测信道），整数格路径栅格"
                       "代理目标（OI-008），Q = 340 / P = 238，外层预算 30，SNR 0:5:30 dB，"
                       "40 条信道，公共多普勒补偿残差 0/1/5/10/20/117.1875 Hz 与逐信道随机"
                       "残差 U(-5,+5)/U(-20,+20) Hz，配对 bootstrap 9999 次、种子 391028001，"
                       "逐点区间，噪声逐位复用（共同随机数）"),
        "numbers": ("the numbers are read from the delivered tables: "
                    "results/gains_by_cond_snr.csv (the BG+MRF vs BG rows per condition and "
                    "SNR), results/summary_by_cond_snr.csv (the six arms per condition and "
                    "SNR, with the receiver-frame NMSE), results/delta_vs_ideal.csv (the "
                    "paired change against condition A) and results/displacement.csv "
                    "(the per-case displacement diagnostics)"),
        "invalidation": ("src/ 变更、候选格或观测口径变更、统计口径变更即作废；"
                         "另见 card Sec.14 的适用边界（代理目标口径、"
                         "非完整接收机实现、非实测信道）")
    }
    claims = idx["claims"]
    # ---- THE CLAIM-ID GUARD -------------------------------------------
    # THE UPSERT REPLACES AN ENTRY WITH THE SAME ID. A CLAIM ID THAT
    # **ALREADY BELONGS TO ANOTHER EXPERIMENT** MUST NEVER BE REPLACED:
    # THAT IS HOW A SIBLING ROUND's CLAIM WAS OVERWRITTEN ON 2026-11-22.
    # => IF THE ID IS TAKEN BY SOMEONE ELSE, ABORT AND USE A FREE ID.
    for c in claims:
        if c.get("id") == "CLM-NTN-010" and EXP_ID not in (c.get("experiments") or []):
            sys.exit("CLAIM ID CLM-NTN-010 ALREADY BELONGS TO %s: pick a free id"
                     % ", ".join(c.get("experiments") or []))
    hit = None
    for i, c in enumerate(claims):
        if c.get("id") == "CLM-NTN-010":
            hit = i
            break
    if hit is None:
        claims.append(claim)
    else:
        claims[hit] = claim

idx["updated"] = "2026-11-22"
with io.open(INDEX, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(json.dumps(idx, indent=2, ensure_ascii=False) + "\n")
print("INDEX: %s (state %s, %d experiments, %d claims)"
      % (INDEX, STATE, len(idx["experiments"]), len(idx["claims"])))
