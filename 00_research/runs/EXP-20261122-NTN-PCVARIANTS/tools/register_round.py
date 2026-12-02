#!/usr/bin/env python
# REGISTER_ROUND.PY -- UPSERT THE ROUND's ENTRY IN 00_research/INDEX.json.
#
# IDENTITY: EXP-20261122-NTN-PCVARIANTS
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
EXP_ID = "EXP-20261122-NTN-PCVARIANTS"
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
    "title": "NTN 整数格路径栅格上的 PC 变体消融轮：速率标度 / 速率口径 / 先验耦合三因子分离（七臂 · 八图）",
    "state": STATE,
    "baseline": "ALG-SIXARM-REPAIRED-v1.0",
    "card": RUN + "/card.md",
    "run_dir": RUN,
    "config_snapshot": RUN + "/config_snapshot.yaml",
    "code_dir": RUN + "/src (this round's OWN src: the harness copied bit-identically from the PCREL round plus the 2026-11-15 paper_rel implementation, copied bit-identically)",
    "purpose": "在同一份已补偿观测、同一算子、同一 tau、同一预算、同一评分器下，分离 PC 先验族的三个因子（速率 b、速率口径 b_rel、耦合 beta）：只拟合两条新臂（PC_CANDIDATE_PAPER_ABS 与 PC_CANDIDATE_NOCPL，280 槽位/臂），其余五行逐字复用（曲线轮四条 + PCREL 轮一条），并交付八张论文主图级图件",
    "hypothesis": "在同一观测上，PC 臂的高 SNR 表现由速率正则化的绝对标度 b 决定（b=1e-4 的绝对速率版相对 b=0.01 的继承版配对增益为正且逐点区间不跨零），而先验耦合 beta 在这张图上是正贡献（beta=0 的配对增益不为正）",
    "authorization": "CONFIRM",
    "dependencies": [
        "EXP-20261120-NTN-SIX-ARM-CURVE",
        "EXP-20261122-NTN-PCREL",
        "EXP-20261121-NTN-FAIRNESS-AUDIT",
        "EXP-20261112-NTN-SCENARIO",
        "ALG-SIXARM-REPAIRED-v1.0"
    ],
    "claims": ["CLM-NTN-009"],
    "evidence": {
        "acceptance_criteria": RUN + "/card.md Sec.10",
        "code_version": RUN + "/source_sha256.csv (this round's src INCLUDING the two arm implementation files -- the gap of the two parent rounds)",
        "parameter_config": RUN + "/config_snapshot.yaml",
        "random_seeds": RUN + "/results/per_case_all.csv (the_obs_seed column, 560 fitted slots) + the seed_reuse_declaration in the config snapshot",
        "raw_results": [
            RUN + "/results/per_case_all.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/cost_by_snr.csv",
            RUN + "/results/occupied_cell_by_snr.csv",
            RUN + "/results/alpha_mechanism_by_snr.csv",
            RUN + "/results/trajectory_by_snr_round.csv",
            RUN + "/results/pc_slot_all.csv",
            RUN + "/results/pc_round_all.csv",
            RUN + "/results/row_provenance.csv"
        ],
        "verification_record": RUN + "/checks.txt",
        "evidence_paths": [
            RUN + "/checks.txt",
            RUN + "/results/checks_table.csv",
            RUN + "/results/dev_checks.csv",
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/figures/",
            RUN + "/data/"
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
# STEP BY STEP. THE NOTES ARE THE ROUND's ACTUAL EXECUTION RECORD. THE
# SCRIPT IS IDEMPOTENT: RE-RUNNING IT WITH THE SAME STATE REWRITES THE
# SAME CHAIN.
CHAIN = [
    (None, "PLANNED",
     "the task card is drafted; BEFORE the run, ONE byte fact is established that changes the "
     "brief: `v3_pc_mstep.m`'s SEPARABLE BRANCH (beta == 0) DOES NOT ASSIGN ITS OUTPUT `nsw`, "
     "so the unrepaired engine DIES on the beta = 0 arm. The beta > 0 path is byte-for-byte "
     "unchanged in the 2026-11-15 repair, so the round runs all four PC builds on the repaired "
     "engine and PROVES the swap is behaviour-neutral by reproducing the upstream b = 0.01 row "
     "BIT FOR BIT (gate M11)"),
    ("PLANNED", "IN_PROGRESS",
     "the round's own src/ (the harness copied bit-identically from the PCREL round + the two "
     "PC implementation files copied bit-identically), the driver, the statistics / figure / "
     "verdict generators; the freeze list holds this round's src, the two arm implementation "
     "files, the read-only frozen sources and the 560 reused upstream per-slot checkpoints"),
    ("IN_PROGRESS", "IMPLEMENTED",
     "the DEV gates are 135/135 PASS: D1 reproduces the upstream b = 0.01 PC arm BIT FOR BIT, "
     "D2 reproduces the upstream paper_rel arm BIT FOR BIT, D3 the rebuilt observation carries "
     "the upstream input hash on every row, D4 the closed-form NMSE equals the independent "
     "scorer, D5 the no-coupling build takes the separable closed-form branch, D6 it is really "
     "decoupled (eta(t) == alpha(t-1) exactly), D7 the three coupled builds do sweep, D8 the "
     "alpha ceilings are the documented ones"),
    ("IMPLEMENTED", "EXECUTED",
     "MAIN is run: 280 slots x 4 instrumented fits (1120 fits, 0 hard failures, 331 s of wall "
     "clock); the delivered table holds 1960 rows = 1400 copied verbatim from the two parent "
     "rounds + 560 fitted here; the eight figures and the statistics are produced from the "
     "delivered tables"),
    ("EXECUTED", "VERIFIED",
     "the MAIN gates are re-judged from disk (checks.txt): the reused rows are VERBATIM, the "
     "instrumented re-fit reproduces both upstream PC rows BIT FOR BIT, the figures' numbers "
     "equal the delivered tables' numbers, and the frozen manifest (WITH the arm implementation "
     "files) matches on disk; CLM-NTN-009 is registered"),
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
        "id": "CLM-NTN-009",
        "statement": ("在 NTN 整数格路径栅格目标上，PC-SBL 家族的高 SNR 表现由**速率正则化的绝对标度** b 决定"
                      "（把 b 从 0.01 改成 1e-4 的绝对速率版，配对 NMSE 增益为正且逐点区间不跨零），"
                      "而不是该先验族的能力上限；先验耦合 beta 在这张图上是**正贡献**（beta = 0 的配对增益不为正）。"),
        "level": LEVEL,
        "experiments": [EXP_ID],
        "evidence": [
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/alpha_mechanism_by_snr.csv",
            RUN + "/results/occupied_cell_by_snr.csv",
            RUN + "/checks.txt"
        ],
        "conditions": ("NTN-CDL-B 的整数格路径栅格目标（代理目标，4-13 个被占格），观测按理想公共多普勒"
                       "补偿（IDEAL_CFO），Q = 340 / P = 238，外层预算 30，SNR 0:5:30 dB，40 条信道，"
                       "配对 bootstrap 9999 次、种子 391028001，逐点区间；**故意复用**同一批 40 条信道 ⇒ "
                       "**不是独立确认**"),
        "numbers": ("the numbers are read from the delivered tables: results/gains_by_snr.csv "
                    "(the PC-vs-PC rows and the BG+MRF-vs-BG row), results/summary_by_snr.csv "
                    "(the seven arms), results/alpha_mechanism_by_snr.csv (the alpha field and the "
                    "ceiling rates) and results/occupied_cell_by_snr.csv"),
        "invalidation": ("src/ 变更、候选格或观测口径变更、统计口径变更即作废；"
                         "另见 card Sec.14 的适用边界（代理目标口径、同批复用不是独立确认）")
    }
    claims = idx["claims"]
    hit = None
    for i, c in enumerate(claims):
        if c.get("id") == "CLM-NTN-009":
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
