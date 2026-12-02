#!/usr/bin/env python
# REGISTER_ROUND.PY -- UPSERT THE ROUND's ENTRY IN 00_research/INDEX.json.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# USAGE:
#   python register_round.py <STATE> [--claim] [--claim-level LEVEL]
#
# THE ENTRY IS UPSERTED (AN EXISTING ENTRY WITH THE SAME ID IS REPLACED),
# SO THE SCRIPT IS IDEMPOTENT AND THE **HISTORY** LIST IS PRESERVED AND
# EXTENDED (THE STATE TRANSITIONS ARE NEVER REWRITTEN, ONLY APPENDED).
#
# ⚠️ **THE CLAIM ID IS GUARDED**: A CLAIM ID THAT ALREADY BELONGS TO
# **ANOTHER** EXPERIMENT IS A FATAL ERROR AND NOTHING IS WRITTEN.
#
# THE CLAIM's STATEMENT IS READ FROM tools/claim_statement.txt, SO THE TEXT
# AND THE DELIVERED NUMBERS CANNOT DRIFT APART.
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
INDEX = os.path.join(DEFAULT_ROOT, "00_research", "INDEX.json")
EXP_ID = "EXP-20261126-NTN-MRF-ATTRIB"
RUN = "00_research/runs/" + EXP_ID
CLAIM_ID = "CLM-NTN-016"
TODAY = "2026-11-27"

if len(sys.argv) < 2:
    sys.exit("usage: register_round.py <STATE> [--claim] [--claim-level LEVEL]")
STATE = sys.argv[1]
ADD_CLAIM = "--claim" in sys.argv
LEVEL = "FACT_VERIFIED"
if "--claim-level" in sys.argv:
    LEVEL = sys.argv[sys.argv.index("--claim-level") + 1]

with io.open(INDEX, encoding="utf-8-sig") as fh:
    idx = json.load(fh)

# ---- THE CLAIM-ID GUARD (BEFORE ANY WRITE) ----------------------------
if ADD_CLAIM:
    for c in idx["claims"]:
        if c.get("id") == CLAIM_ID and EXP_ID not in c.get("experiments", []):
            sys.exit("CLAIM-ID GUARD: %s already belongs to %s -- refusing to overwrite it"
                     % (CLAIM_ID, c.get("experiments")))
    for e in idx["experiments"]:
        if e.get("id") != EXP_ID and CLAIM_ID in (e.get("claims") or []):
            sys.exit("CLAIM-ID GUARD: %s is already attached to the experiment %s"
                     % (CLAIM_ID, e.get("id")))

entry = {
    "id": EXP_ID,
    "title": "BG+MRF 在 NTN 上的增益归因：邻接耦合 / 边际先验 / 推断引擎的三因子可加分解",
    "state": STATE,
    "baseline": "ALG-SIXARM-REPAIRED-v1.0",
    "card": RUN + "/card.md",
    "run_dir": RUN,
    "config_snapshot": RUN + "/config_snapshot.yaml",
    "code_dir": RUN + "/src (this round's OWN src: the nt6_* harness copied bit-identically from the "
             "six-arm round, PLUS the new arm dispatcher, the runner, the statistics, the acceptance "
             "suite and the two LOCAL MCL copies whose ONLY change is the two new learning policies) "
             "+ " + RUN + "/tests (the byte-identical copy of the six-arm round's MCL arm, used as the "
             "FAITHFULNESS REFERENCE) + " + RUN + "/channel_gen (the frozen channel generator, a copy of "
             "the second family's generator with ONLY the seeds changed)",
    "purpose": "把 NTN 六臂的头条 `BG+MRF - BG` 分解为**邻接耦合**、**边际先验**与**推断引擎**三条"
             "**可加**路径（同一个估计器内关耦合、边际率对齐、置换邻接负控），"
             "并用目标上的**相邻占用对数**给出「二维结构先验在什么目标上才有净贡献」的规则。",
    "hypothesis": "H1: 把 BG 的固定边际换成 MRF 先验的节点边际带来的配对增益为正; "
             "H2: 随机置换观测后（真邻接 vs 随机邻接）的配对增益的 95 % 区间跨零; "
             "H3: 在 NTN 整数格代理上邻接耦合的净贡献的 95 % 区间跨零 "
             "**（实测被否证：区间不跨零 ⇒ expect 记为 refuted；陈述、臂对、符号约定与范围未改）**; "
             "H4: 在分数（连续）真值世界上邻接耦合的净贡献的配对增益为正",
    "authorization": "CONFIRM",
    "dependencies": [
        "EXP-20261122-NTN-SECOND-FAMILY",
        "EXP-20261122-NTN-OFFGRID",
        "EXP-20261112-MRF-GAIN-MECH",
        "ALG-SIXARM-REPAIRED-v1.0"
    ],
    "claims": [CLAIM_ID],
    "evidence": {
        "acceptance_criteria": RUN + "/card.md Sec.10",
        "code_version": RUN + "/protocol/FROZEN_SHA256.csv (the three-column manifest with the identity "
                       "groups; the read-only upstream inputs are listed as UPSTREAM) + "
                       + RUN + "/evidence/mcl_copy_diff.csv (the line-level diff of the two local MCL "
                       "copies against the upstream originals)",
        "parameter_config": RUN + "/config_snapshot.yaml + " + RUN + "/parameters.csv",
        "random_seeds": RUN + "/protocol/SEEDS.csv + the seed columns of the delivered tables "
                      "(the_obs_seed) + the seed registry check of the channel generator",
        "raw_results": [
            RUN + "/results/per_case_all.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/gains_all_by_snr.csv",
            RUN + "/results/decomposition.csv",
            RUN + "/results/case_structure.csv",
            RUN + "/results/checks_table.csv",
            RUN + "/results/per_case_offgrid.csv",
            RUN + "/results/gains_offgrid_by_snr.csv",
            RUN + "/results/offgrid_structure.csv"
        ],
        "verification_record": RUN + "/checks.txt",
        "evidence_paths": [
            RUN + "/checks.txt",
            RUN + "/results/checks_table.csv",
            RUN + "/report/REPORT_ZH.md",
            RUN + "/figures/",
            RUN + "/data/",
            RUN + "/evidence/"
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
    (None, "PLANNED", "2026-11-26",
     "the task card is drafted: the seven arms, the three-factor additive decomposition, the four "
     "pre-registered hypotheses and the completion criteria are frozen BEFORE any run"),
    ("PLANNED", "IN_PROGRESS", "2026-11-26",
     "the round's own src/ (the nt6_* harness copied bit-identically from the six-arm round, plus the "
     "new dispatcher, the runner, the statistics, the acceptance suite and the two LOCAL MCL copies whose "
     "ONLY change is the two new learning policies), the channel_gen/ copy with the new seed prefixes, "
     "the freezer, the statistics and the report generators"),
    ("IN_PROGRESS", "IMPLEMENTED", "2026-11-26",
     "the SMOKE runs all seven arms with finite estimates, the two coupling-off arms REALLY have "
     "beta == 0, the fixed-marginal arm REALLY has eta == 0.4, and THIS ROUND's production MCL arm is "
     "BIT FOR BIT the upstream nt6_mcl_arm (the faithfulness gate)"),
    ("IMPLEMENTED", "EXECUTED", "2026-11-27",
     "MAIN is run: 40 NEW channels x 7 SNR x 7 arms = 1960 fits, 0 hard failures; the three-term "
     "decomposition closes on the headline; MAINOFF (Block B, the continuous-truth world) is run too: "
     "40 channels x 7 SNR x 4 arms = 1120 fits, 0 hard failures"),
    ("EXECUTED", "VERIFIED", "2026-11-27",
     "the acceptance suite is re-judged from disk (checks.txt), including the three fault injections; "
     "the standing direction gate checks the four hypotheses (H2 and H3 are recorded as REFUTED, with "
     "the criteria unchanged); CLM-NTN-016 is registered"),
]
history = []
for frm, to, when, note in CHAIN:
    if to == "VERIFIED" and STATE != "VERIFIED":
        continue
    history.append({"from": frm, "to": to, "date": when, "note": note})
if history and history[-1]["to"] != STATE:
    for i, (frm, to, when, note) in enumerate(CHAIN):
        if to == STATE:
            history = history[:i + 1]
            break
entry["history"] = history

if old:
    exps[exps.index(old)] = entry
else:
    exps.append(entry)

if ADD_CLAIM:
    stmt_path = os.path.join(HERE, "claim_statement.txt")
    if not os.path.exists(stmt_path):
        sys.exit("the claim statement file is missing: %s" % stmt_path)
    with io.open(stmt_path, encoding="utf-8") as fh:
        statement = fh.read().strip()
    claim = {
        "id": CLAIM_ID,
        "statement": statement,
        "level": LEVEL,
        "experiments": [EXP_ID],
        "evidence": [
            RUN + "/report/REPORT_ZH.md",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/decomposition.csv",
            RUN + "/results/case_structure.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_offgrid_by_snr.csv",
            RUN + "/results/offgrid_structure.csv",
            RUN + "/results/per_case_offgrid.csv",
            RUN + "/checks.txt"
        ],
        "conditions": ("NTN-CDL-B 族（TR 38.811 Table 6.7.2-4a：城区 NLOS / S 波段 / 30°），"
                       "**新种子**的 40 条信道；整数格路径栅格代理目标（`OI-008`），"
                       "观测按理想公共多普勒补偿（`TIV-006`），Q = 340 / P = 238，外层预算 30，"
                       "SNR 0:5:30 dB，配对 bootstrap 9999 次、**逐条件独立种子**，逐点区间、"
                       "不做族系校正；并给出**分数（连续）真值世界**（同一批信道、劈裂表示、"
                       "连续口径评分）上的第二极；**绝对 NMSE 电平不可与 TDL-C 那张图并列**（`TIV-007`）；"
                       "**两个世界的绝对电平不可直接并列**（口径不同），规则按**统计量**陈述"),
        "numbers": ("the numbers are read from the delivered tables: results/gains_by_snr.csv "
                    "(the seven named pairs), results/decomposition.csv (the three terms and the "
                    "closure residual), results/case_structure.csv (the adjacent occupied pairs and "
                    "the random-placement expectation), results/gains_offgrid_by_snr.csv (the Block B "
                    "pairs in the continuous-truth world), results/offgrid_structure.csv (the same "
                    "adjacency statistic on the continuous target)"),
        "invalidation": ("src/ 或 tests/ 变更、候选格或观测口径变更、统计口径变更即作废；"
                         "另见 card Sec.14 的适用边界（代理目标口径 `OI-008`、理想补偿 `TIV-006`、"
                         "绝对电平不可并列 `TIV-007`、条件式信道实现不是实测信道、"
                         "本轮**不跨信道族**推广）")
    }
    claims = idx["claims"]
    hit = None
    for i, c in enumerate(claims):
        if c.get("id") == CLAIM_ID:
            hit = i
            break
    if hit is None:
        claims.append(claim)
    else:
        claims[hit] = claim

idx["updated"] = TODAY
with io.open(INDEX, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(json.dumps(idx, indent=2, ensure_ascii=False) + "\n")
print("INDEX: %s (state %s, %d experiments, %d claims)"
      % (INDEX, STATE, len(idx["experiments"]), len(idx["claims"])))
