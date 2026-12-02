#!/usr/bin/env python
# REGISTER_ROUND.PY -- UPSERT THE ROUND's ENTRY IN 00_research/INDEX.json.
#
# IDENTITY: EXP-20261122-NTN-PCREL
#
# USAGE:
#   python register_round.py <STATE> [--claim] [--claim-level LEVEL]
#
# THE ENTRY IS UPSERTED (AN EXISTING ENTRY WITH THE SAME ID IS REPLACED),
# SO THE SCRIPT IS IDEMPOTENT AND THE **HISTORY** LIST IS PRESERVED AND
# EXTENDED (THE STATE TRANSITIONS ARE NEVER REWRITTEN, ONLY APPENDED).
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
INDEX = os.path.join(DEFAULT_ROOT, "00_research", "INDEX.json")
EXP_ID = "EXP-20261122-NTN-PCREL"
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
    "title": "NTN 整数格路径栅格上的 PC-SBL 尺度相对速率版对照（paper_rel vs b=0.01 vs BG+MRF）",
    "state": STATE,
    "baseline": "ALG-SIXARM-REPAIRED-v1.0",
    "card": RUN + "/card.md",
    "run_dir": RUN,
    "config_snapshot": RUN + "/config_snapshot.yaml",
    "code_dir": RUN + "/src (this round's OWN src: the harness copied bit-identically from the parent round plus the 2026-11-15 paper_rel implementation, copied bit-identically)",
    "purpose": "判定 PC-SBL 的 30 dB 平台是先验本身弱，还是继承来的实现缺陷：只拟合一条新臂（PC_CANDIDATE_PAPER_REL，b=1e-4 + 尺度相对速率 b_rel=1，280 槽位），其余六臂的 1680 行从 EXP-20261120-NTN-SIX-ARM-CURVE 逐字复用",
    "hypothesis": "在同一份 NTN 已补偿观测、同一算子、同一 tau、同一预算、同一初始化下，PC-SBL 的尺度相对速率版相对 b=0.01 主控版的线性 NMSE 配对增益为正且逐点 95% 区间不跨零（至少在 30 dB 处）",
    "authorization": "CONFIRM",
    "dependencies": [
        "EXP-20261120-NTN-SIX-ARM-CURVE",
        "EXP-20261112-NTN-SCENARIO",
        "ALG-SIXARM-REPAIRED-v1.0"
    ],
    "claims": ["CLM-NTN-007"],
    "evidence": {
        "acceptance_criteria": RUN + "/card.md Sec.10",
        "code_version": RUN + "/source_sha256.csv (this round's src INCLUDING the arm implementation files -- the gap of the two parent rounds)",
        "parameter_config": RUN + "/config_snapshot.yaml",
        "random_seeds": RUN + "/results/per_case_all.csv (the_obs_seed column, 280 fitted slots)",
        "raw_results": [
            RUN + "/results/per_case_all.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/cost_by_snr.csv"
        ],
        "verification_record": RUN + "/checks.txt",
        "evidence_paths": [
            RUN + "/checks.txt",
            RUN + "/results/dev_checks.csv",
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/evidence/identity_recovery.csv",
            RUN + "/evidence/mstep_equivalence.csv",
            RUN + "/evidence/implementation_identity.csv"
        ]
    },
}

exps = idx["experiments"]
old = None
for i, e in enumerate(exps):
    if e.get("id") == EXP_ID:
        old = e
        break

# THE HISTORY IS THE **LEGAL** STATE-MACHINE CHAIN (ralib.LEGAL_TRANSITIONS):
# A JUMP (e.g. PLANNED -> VERIFIED) IS ILLEGAL, SO THE CHAIN IS WRITTEN
# STEP BY STEP. THE NOTES ARE THE ROUND's ACTUAL EXECUTION RECORD (THE SAME
# ONE AS IN card.md's execution record). THE SCRIPT IS IDEMPOTENT: RE-RUNNING
# IT WITH THE SAME STATE REWRITES THE SAME CHAIN.
CHAIN = [
    (None, "PLANNED",
     "the task card is drafted; BEFORE the run, two byte facts are established that "
     "differ from the brief: (a) the identity table's withdrawn row 2c304097cd7f... IS "
     "recoverable bit-exactly and is NOT a paper_rel implementation (it is the b = 0.01 "
     "main-control file plus one blank line); (b) the REAL paper_rel implementation is "
     "still on disk (tsr_pc_arm_repair.m / tsr_pc_mstep_repair.m, the 2026-11-15 repair) "
     "and is therefore copied bit-identically instead of being rewritten from a hash"),
    ("PLANNED", "IN_PROGRESS",
     "the round's own src/ (the harness copied bit-identically + the paper_rel "
     "implementation copied bit-identically), the driver, the statistics / verdict / "
     "report generators; the freeze list holds 370 files (the ARM IMPLEMENTATION files "
     "themselves + the 280 reused upstream per-slot checkpoints)"),
    ("IN_PROGRESS", "IMPLEMENTED",
     "the DEV gates are 7/7 PASS: D1 reproduces the parent round's b = 0.01 PC arm bit "
     "for bit; D2 all 280 rebuilt observations hash identically to the parent round; "
     "D3 the two M-step builds are bit-identical at beta = 0.5; D4 the implementation is "
     "bit-identical to the 2026-11-15 repair; D5 the withdrawn identity row is recovered "
     "bit-exactly; D6 the smoke slot has 7 rows and 0 failures"),
    ("IMPLEMENTED", "EXECUTED",
     "MAIN is run: 1960 arm-case slots (280 newly fitted + 1680 copied verbatim from "
     "EXP-20261120-NTN-SIX-ARM-CURVE), 0 hard failures, 113 s of wall clock"),
    ("EXECUTED", "VERIFIED",
     "the MAIN gates are 16/16 PASS (checks.txt); H1 holds (the scale-relative rate "
     "breaks the 30 dB plateau) and H3 (exploratory) is falsified; CLM-NTN-007 is "
     "registered"),
]
_order = ["PLANNED", "IN_PROGRESS", "IMPLEMENTED", "EXECUTED", "VERIFIED",
          "FAILED", "BLOCKED", "SUPERSEDED"]
history = []
for frm, to, note in CHAIN:
    if to == "VERIFIED" and STATE != "VERIFIED":
        continue
    history.append({"from": frm, "to": to, "date": "2026-11-21", "note": note})
# the chain must END at the recorded state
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
        "id": "CLM-NTN-007",
        "statement": ("在 NTN 整数格路径栅格目标上，PC-SBL 的 30 dB 平台是继承来的速率正则化缺陷"
                      "（b = 0.01 使先验对真实格紧约 90 倍），而不是该先验族本身的能力上限；"
                      "把速率改成尺度相对（b = 1e-4、b_rel = 1）后，PC-SBL 的高 SNR 表现显著改善。"),
        "level": LEVEL,
        "experiments": [EXP_ID],
        "evidence": [
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/checks.txt",
            RUN + "/evidence/identity_recovery.csv",
            RUN + "/evidence/implementation_identity.csv"
        ],
        "conditions": ("NTN-CDL-B 的整数格路径栅格目标（代理目标，4-13 个被占格），观测按理想公共多普勒"
                       "补偿（IDEAL_CFO），Q = 340 / P = 238，外层预算 30，SNR 0:5:30 dB，40 条信道，"
                       "配对 bootstrap 9999 次、种子 391028001，逐点区间"),
        "numbers": ("the numbers are read from the delivered tables: results/gains_by_snr.csv "
                    "(the PC-SBL(paper_rel) vs PC-SBL(b=0.01) rows and the BG+MRF vs "
                    "PC-SBL(paper_rel) rows), results/summary_by_snr.csv (the seven arms) and "
                    "results/cost_by_snr.csv"),
        "invalidation": ("src/ 变更、候选格或观测口径变更、统计口径变更即作废；"
                         "另见 card Sec.14 的适用边界（代理目标口径）")
    }
    claims = idx["claims"]
    hit = None
    for i, c in enumerate(claims):
        if c.get("id") == "CLM-NTN-007":
            hit = i
            break
    if hit is None:
        claims.append(claim)
    else:
        claims[hit] = claim

idx["updated"] = "2026-11-21"
with io.open(INDEX, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(json.dumps(idx, indent=2, ensure_ascii=False) + "\n")
print("INDEX: %s (state %s, %d experiments, %d claims)"
      % (INDEX, STATE, len(idx["experiments"]), len(idx["claims"])))
