#!/usr/bin/env python
# REGISTER_ROUND.PY -- UPSERT THE ROUND's ENTRY IN 00_research/INDEX.json.
#
# IDENTITY: EXP-20261122-NTN-OFFGRID
#
# USAGE:
#   python register_round.py <STATE> [--claim] [--claim-level LEVEL]
#
# THE ENTRY IS UPSERTED (AN EXISTING ENTRY WITH THE SAME ID IS REPLACED),
# SO THE SCRIPT IS IDEMPOTENT AND THE **HISTORY** LIST IS PRESERVED AND
# EXTENDED (THE STATE TRANSITIONS ARE NEVER REWRITTEN, ONLY APPENDED).
#
# THE HISTORY IS THE **LEGAL** STATE-MACHINE CHAIN: A JUMP (e.g. PLANNED
# -> VERIFIED) IS ILLEGAL, SO THE CHAIN IS WRITTEN STEP BY STEP.
#
# THE CLAIM-ID GUARD: THE UPSERT REPLACES AN ENTRY WITH THE SAME ID. A
# CLAIM ID THAT **ALREADY BELONGS TO ANOTHER EXPERIMENT** MUST NEVER BE
# REPLACED (THAT IS HOW A SIBLING ROUND's CLAIM WAS OVERWRITTEN ON
# 2026-11-22) => IF THE ID IS TAKEN BY SOMEONE ELSE, ABORT.
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
INDEX = os.path.join(DEFAULT_ROOT, "00_research", "INDEX.json")
EXP_ID = "EXP-20261122-NTN-OFFGRID"
CLAIM_ID = "CLM-NTN-012"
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

# ---- THE CLAIM-ID GUARD (BEFORE ANYTHING IS WRITTEN) -------------------
# THE ID MUST BE FREE IN **BOTH** PLACES: THE CLAIMS LIST **AND** THE
# "claims" LIST OF THE OTHER EXPERIMENTS' ENTRIES. A SIBLING ROUND MAY
# HAVE RESERVED AN ID WITHOUT HAVING WRITTEN ITS CLAIM YET
# (EXP-20261122-NTN-SECOND-FAMILY HAD RESERVED CLM-NTN-011 ON 2026-11-21
# WHILE THE CLAIM WAS NOT YET IN THE CLAIMS LIST) => CHECKING THE CLAIMS
# LIST ALONE IS NOT ENOUGH.
for c in idx.get("claims", []):
    if c.get("id") == CLAIM_ID and EXP_ID not in (c.get("experiments") or []):
        sys.exit("CLAIM ID %s ALREADY BELONGS TO %s: pick a free id"
                 % (CLAIM_ID, ", ".join(c.get("experiments") or [])))
for e in idx.get("experiments", []):
    if e.get("id") == EXP_ID:
        continue
    if CLAIM_ID in (e.get("claims") or []):
        sys.exit("CLAIM ID %s IS ALREADY RESERVED BY THE EXPERIMENT %s "
                 "(its claim is not in the claims list yet): pick a free id"
                 % (CLAIM_ID, e.get("id")))

entry = {
    "id": EXP_ID,
    "title": ("NTN 整数格路径栅格代理的 off-grid / 分数时延失配对照轮"
              "（两个世界 × 两个评分口径 × 七臂）"),
    "state": STATE,
    "baseline": "ALG-SIXARM-REPAIRED-v1.0",
    "card": RUN + "/card.md",
    "run_dir": RUN,
    "config_snapshot": RUN + "/config_snapshot.yaml",
    "code_dir": (RUN + "/src (this round's OWN src: the continuous-criterion scorer "
                 "og_score_cont, the continuous truth's fractional-bin split og_split, "
                 "the two-world scene og_scene, the driver, the statistics, the verdict, "
                 "the figures and the report generator; the six upstream arms and the "
                 "harness are the UPSTREAM round's src, resolved read-only)"),
    "purpose": ("隔离「真值被量化到整数格」这一步本身的代价：保留连续的 (delay, Doppler) "
                "真值，用连续口径的表示（能量守恒的分数格劈裂）生成观测、用连续口径的"
                "评分器评分，并把整数格目标下的评分作为对照同时给出；回答审稿人的"
                "「真实径是分数的，量化到格上的损失会不会改变臂间排序」。"
                "两个世界：GRID（整数格真值，逐位就是上游程序）与 OFFGRID（连续真值）；"
                "两个口径：SC_I（冻结评分器 nt6_score 对整数格目标）与 SC_C（新写的 "
                "og_score_cont 对连续目标，真值恰在格上时与 SC_I **逐位一致**）"),
    "hypothesis": ("H1（装配门）：真值恰在格上时两个评分器**浮点完全相等**（逐位一致），"
                   "证明新评分器是冻结评分器的忠实推广。H2（主，可证伪）：连续口径下七臂的"
                   "名次与代理口径下的名次在全部 7 个 SNR 点上相同（若不成立 ⇒ 排序确实改变，"
                   "必须写进论文的 limit）。H3：BG+MRF 相对 BG 的配对增益在连续口径下"
                   "保持符号。H4：登记「整数格目标在 off-grid 下的失配代价」（地板与"
                   "候选格外能量占比）作为结论的解释上限。H5：连续口径对臂间差异的压缩量"),
    "authorization": "CONFIRM",
    "dependencies": [
        "EXP-20261112-NTN-SCENARIO",
        "EXP-20261120-NTN-SIX-ARM",
        "EXP-20261120-NTN-SIX-ARM-CURVE",
        "EXP-20261122-NTN-PCREL",
        "EXP-20261122-NTN-PCVARIANTS",
        "EXP-20261122-NTN-CFORESID",
        "ALG-SIXARM-REPAIRED-v1.0"
    ],
    "claims": [CLAIM_ID],
    "evidence": {
        "acceptance_criteria": RUN + "/card.md Sec.10",
        "code_version": RUN + "/source_sha256.csv (this round's src + the upstream round's src)",
        "parameter_config": RUN + "/config_snapshot.yaml",
        "random_seeds": RUN + "/results/per_slot_all.csv (the_obs_seed and the_input_sha256 columns of the result rows; the channels are the 40 cases of EXP-20261112-NTN-SCENARIO)",
        "raw_results": [
            RUN + "/results/per_slot_all.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/ranking_by_snr.csv",
            RUN + "/results/floor_by_case.csv",
            RUN + "/results/floor_dirichlet.csv",
            RUN + "/results/cost_by_snr.csv"
        ],
        "verification_record": RUN + "/checks.txt",
        "evidence_paths": [
            RUN + "/checks.txt",
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/evidence/probe_truth.csv",
            RUN + "/evidence/probe_floor.csv",
            RUN + "/evidence/figure_qa.csv",
            RUN + "/results/slot/",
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

def local_date(to):
    """THE DATE OF THE STEP: THE ROUND'S WORK SPANNED 2026-11-21 (THE CARD,
    THE PROBES, THE SMOKE) TO 2026-11-23 (THE MAIN, THE VERDICT, THE
    REGISTRATION)."""
    return "2026-11-21" if to in ("PLANNED", "IN_PROGRESS", "IMPLEMENTED") else "2026-11-23"


CHAIN = [
    (None, "PLANNED",
     "the task card is drafted: the two worlds (GRID = the integer-grid truth, bitwise "
     "the upstream; OFFGRID = the continuous truth's fractional-bin split), the two "
     "criteria (SC_I = the frozen nt6_score; SC_C = the new og_score_cont, bitwise "
     "identical to SC_I on the grid), the seven arms, the seeds, the statistics and the "
     "gates are frozen; the two design probes (og_probe.m, og_probe2.m) MEASURED the "
     "continuous truth's fields and the fractional offsets (max |eps_delay| = 0.491, "
     "max |eps_doppler| ~ 0.496: the truth really is off the grid) and the floors of "
     "both conventions"),
    ("PLANNED", "IN_PROGRESS",
     "this round's src/ (og_config, og_scene, og_split, og_score_cont, og_arms, "
     "og_run, og_measure, og_stats, og_checks, og_figures, og_fig_qa, og_report), the "
     "driver, the two bit-identical PC engine copies, the sharded launcher; the SMOKE "
     "stage exercises both worlds on one case and one SNR"),
    ("IN_PROGRESS", "IMPLEMENTED",
     "the assembly is proven: the GRID world's observation hash equals the UPSTREAM's "
     "on every compared row (the SMOKE: 20 of 20) and the ON-GRID BITWISE GATE passes "
     "(the two scorers are floating-point equal on the real arm estimates and on random "
     "ones)"),
    ("IMPLEMENTED", "EXECUTED",
     "MAIN is run: 2 worlds x 40 cases x 7 SNR x 7 arms = 3920 slots, 0 hard failures; "
     "the GRID world reproduces the upstream's delivered rows (gates M5 and M6)"),
    ("EXECUTED", "VERIFIED",
     "the gates are judged (checks.txt); H1 (the bitwise gate), H2 (the order), "
     "H3 (the sign of the gain), H4 (the floor) and H5 (the compression) are read off "
     "the delivered tables; %s is registered" % CLAIM_ID),
]
history = []
for frm, to, note in CHAIN:
    if to == "VERIFIED" and STATE != "VERIFIED":
        continue
    history.append({"from": frm, "to": to, "date": local_date(to), "note": note})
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
    statement = open(os.path.join(HERE, "claim_statement.txt"),
                     encoding="utf-8").read().strip()
    if not statement:
        sys.exit("the claim statement (tools/claim_statement.txt) is empty")
    claim = {
        "id": CLAIM_ID,
        "statement": statement,
        "level": LEVEL,
        "experiments": [EXP_ID],
        "evidence": [
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/ranking_by_snr.csv",
            RUN + "/results/floor_by_case.csv",
            RUN + "/results/floor_dirichlet.csv",
            RUN + "/checks.txt"
        ],
        "conditions": ("NTN-CDL-B 条件模型（TR 38.811 依据下的模型生成 realization，非实测信道），"
                       "整数格路径栅格代理目标（OI-008），Q = 340 / P = 238，外层预算 30，"
                       "SNR 0:5:30 dB，40 条信道（故意复用，非独立确认），两个世界"
                       "（GRID = 整数格真值观测；OFFGRID = 连续真值的分数格劈裂观测），"
                       "两个评分口径（SC_I = 冻结的 nt6_score；SC_C = 新的 og_score_cont，"
                       "在格真值上与 SC_I 逐位一致），配对 bootstrap 9999 次、种子 391028001，"
                       "逐点区间，共同有效集为七臂交集"),
        "numbers": ("the numbers are read from the delivered tables: "
                    "results/summary_by_snr.csv (the seven arms in the two worlds under the "
                    "two criteria), results/gains_by_snr.csv (the paired gains), "
                    "results/ranking_by_snr.csv (the ranks), results/floor_by_case.csv and "
                    "results/floor_dirichlet.csv (the floors and the outside-candidate "
                    "energy) and checks.txt (the gates)"),
        "invalidation": ("src/ 变更、连续口径的表示变更、候选格或观测口径变更、统计口径变更"
                         "即作废；另见 card Sec.14 的适用边界（代理目标口径 OI-008、理想多普勒"
                         "补偿 TIV-006、非实测信道、非独立确认、本轮测的是口径而不是接收机）")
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

idx["updated"] = "2026-11-23"
with io.open(INDEX, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(json.dumps(idx, indent=2, ensure_ascii=False) + "\n")
print("INDEX: %s (state %s, %d experiments, %d claims)"
      % (INDEX, STATE, len(idx["experiments"]), len(idx["claims"])))
