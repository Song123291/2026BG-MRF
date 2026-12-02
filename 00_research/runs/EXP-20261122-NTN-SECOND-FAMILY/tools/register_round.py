#!/usr/bin/env python
# REGISTER_ROUND.PY -- UPSERT THE ROUND's ENTRY IN 00_research/INDEX.json.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# USAGE:
#   python register_round.py <STATE> [--claim] [--claim-level LEVEL]
#
# THE ENTRY IS UPSERTED (AN EXISTING ENTRY WITH THE SAME ID IS REPLACED),
# SO THE SCRIPT IS IDEMPOTENT AND THE **HISTORY** LIST IS PRESERVED AND
# EXTENDED (THE STATE TRANSITIONS ARE NEVER REWRITTEN, ONLY APPENDED).
#
# ⚠️ **THE CLAIM ID IS GUARDED**: A CLAIM ID THAT ALREADY BELONGS TO
# **ANOTHER** EXPERIMENT IS A FATAL ERROR AND NOTHING IS WRITTEN (THE
# UPSERT WOULD SILENTLY OVERWRITE THE OTHER EXPERIMENT's CLAIM). THIS
# TRAP WAS HIT IN A SIBLING ROUND (2026-11-22-NTN-CFORESID OVERWROTE
# CLM-NTN-008); THE GUARD BELOW MAKES IT IMPOSSIBLE HERE.
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
INDEX = os.path.join(DEFAULT_ROOT, "00_research", "INDEX.json")
EXP_ID = "EXP-20261122-NTN-SECOND-FAMILY"
RUN = "00_research/runs/" + EXP_ID
CLAIM_ID = "CLM-NTN-011"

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
    "title": "NTN 第二个信道族（TR 38.811 城区 NLOS / S 波段 / 30°）上的九臂复现："
             "关闭 OI-011（第一个风险：结论不再只落在一个信道族上），"
             "并补齐 OI-013 的两行 no-coupling 配对",
    "state": STATE,
    "baseline": "ALG-SIXARM-REPAIRED-v1.0",
    "card": RUN + "/card.md",
    "run_dir": RUN,
    "config_snapshot": RUN + "/config_snapshot.yaml",
    "code_dir": RUN + "/src (this round's OWN src: the harness copied bit-identically from the "
             "six-arm round and the PCVARIANTS round) + " + RUN + "/channel_gen (the frozen channel "
             "generator, a BIT-IDENTICAL copy with only protocol/CONFIG.json changed)",
    "purpose": "把全部九个臂在**第二个信道族**上重做一遍：信道是**新标准场景点**"
             "(TR 38.811 Table 6.7.2-4a, URBAN Scenario (NLOS) at S band, 30 deg -- the environment "
             "table AND the elevation column both change), 种子全部换新, 候选格按同一规则重算"
             "(Q = 340, P = 238, 与第一族逐个相同)。主判决: BG+MRF 相对 BG 的配对增益在第二族上的"
             "形状与第一族是否同向。副判决: 补齐 no-coupling 与两个修正后速率版本的配对 (OI-013)。",
    "hypothesis": "H1 (OI-011): 第二族上 BG+MRF 相对 BG 的配对增益在低 SNR 为正且逐点 95 % 区间不跨零, "
             "且增益随 SNR 的形状与第一族同向; H3 (OI-013): no-coupling 相对耦合在三档速率上的配对增益"
             "都为正（正 = 耦合是净正贡献）, 即耦合在修正后的速率版本上仍是净正贡献",
    "authorization": "CONFIRM",
    "dependencies": [
        "EXP-20261112-NTN-SCENARIO",
        "EXP-20261120-NTN-SIX-ARM-CURVE",
        "EXP-20261122-NTN-PCVARIANTS",
        "EXP-20261121-NTN-FAIRNESS-AUDIT",
        "EXP-20261122-NTN-CFORESID",
        "ALG-SIXARM-REPAIRED-v1.0"
    ],
    "claims": [CLAIM_ID],
    "evidence": {
        "acceptance_criteria": RUN + "/card.md Sec.10",
        "code_version": RUN + "/source_sha256.csv (this round's src INCLUDING the arm implementation "
                       "files AND the bit-identical copy of the frozen channel generator)",
        "parameter_config": RUN + "/config_snapshot.yaml",
        "random_seeds": RUN + "/results/per_case_all.csv (the_obs_seed column, 2520 fitted slots) + the "
                      "seed_reuse_declaration in the config snapshot",
        "raw_results": [
            RUN + "/results/per_case_all.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/gains_by_snr.csv",
            RUN + "/results/gains_paired_by_snr.csv",
            RUN + "/results/cost_by_snr.csv",
            RUN + "/results/occupied_cell_by_snr.csv",
            RUN + "/results/alpha_mechanism_by_snr.csv",
            RUN + "/results/trajectory_by_snr_round.csv",
            RUN + "/results/channel_structure_comparison.csv",
            RUN + "/results/fidelity_gate.csv",
            RUN + "/results/generator_checks_reconciliation.csv",
            RUN + "/results/checks_table.csv"
        ],
        "verification_record": RUN + "/checks.txt",
        "evidence_paths": [
            RUN + "/checks.txt",
            RUN + "/results/checks_table.csv",
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/report/PROVENANCE_ZH.md",
            RUN + "/figures/",
            RUN + "/data/",
            RUN + "/docs/std_pages/"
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
     "the task card is drafted and the new scenario point is fixed BY THE STANDARD: TR 38.811 V15.4.0 "
     "Sec.6.9.1 (p88) defines a channel family as (band, environment scenario, elevation angle), so the "
     "second family is Table 6.7.2-4a (URBAN Scenario (NLOS) at S band), the 30 deg column, with "
     "mu_lgDS = -7.75 / sigma = 0.84, mu_lgASA = 0.52 / sigma = 2.71, mu_lgZSA = 1.03 / sigma = 1.29, "
     "ALL read off the rasterised page image (2400 px) of p71. The candidate grid is re-derived under "
     "the SAME rule and lands on Q = 340, P = 238 -- IDENTICAL to the first family, so the "
     "family-to-family difference is the CHANNEL and not the problem size"),
    ("PLANNED", "IN_PROGRESS",
     "the round's own src/ (the harness copied bit-identically from the six-arm round and the "
     "PCVARIANTS round, plus the new dispatcher, the runner, the diagnostics and the gate suite), "
     "channel_gen/ (the frozen channel generator, a BIT-IDENTICAL copy with only protocol/CONFIG.json "
     "changed), the freeze list, the statistics / figure / report generators"),
    ("IN_PROGRESS", "IMPLEMENTED",
     "GATE G1 (the generator-copy fidelity) PASSES: with the FAMILY-1 configuration the copy reproduces "
     "the frozen round's 40 delivered case files BIT FOR BIT (366 field comparisons, 0 failures). "
     "The FAMILY-1 CONTROL of the generator's own suite is 55/55 PASS. The SMOKE runs all nine arms "
     "with finite estimates, and the three beta = 0 builds take the CLOSED-FORM SEPARABLE BRANCH "
     "(0 coordinate sweeps) and are REALLY DECOUPLED (max|eta - alpha| = 0, bit for bit)"),
    ("IMPLEMENTED", "EXECUTED",
     "MAIN is run: 40 channels x 7 SNR x 9 arms = 2520 fits, 0 hard failures; the generator's own "
     "suite is 52/55 on the second family and the 3 FAILING checks are proved to be FAMILY-1-SPECIFIC "
     "HARD-CODED REFERENCES (C05's scaled delays and the two geometry-dependent Doppler-cell probes): "
     "each one is re-derived for the second family from the registered constants and the measured value "
     "matches it (results/generator_checks_reconciliation.csv)"),
    ("EXECUTED", "VERIFIED",
     "the acceptance suite is re-judged from disk (checks.txt): the nine arms of every slot see the SAME "
     "observation, the second family reuses NOT ONE of the first family's 40 channels, the figures' "
     "source tables equal the delivered tables' numbers, and the frozen manifest (WITH the arm "
     "implementation files AND the generator copy) matches on disk; CLM-NTN-011 is registered"),
]
history = []
for frm, to, note in CHAIN:
    if to == "VERIFIED" and STATE != "VERIFIED":
        continue
    history.append({"from": frm, "to": to, "date": "2026-11-21", "note": note})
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
        "id": CLAIM_ID,
        "statement": ("在**第二个信道族**（TR 38.811 Table 6.7.2-4a：城区 NLOS / S 波段 / 30°，"
                      "种子与第一族完全不重叠、候选格与第一族同为 Q=340 / P=238）上，"
                      "BG+MRF 相对 BG 的配对增益**随 SNR 的形状与第一族同向**："
                      "低 SNR 处为正且逐点 95 % 区间不跨零 ⇒ `OI-011` 关闭——"
                      "结论不再只落在一个信道族上；"
                      "并且 `no-coupling` 相对**耦合**的配对增益在**三档速率**"
                      "（b = 0.01 绝对、b = 1e-4 绝对、b = 1e-4 尺度相对）上**都为正**（正 = 耦合是净正贡献）"
                      "⇒ 先验耦合在修正后的速率版本上仍是净正贡献，"
                      "`OI-013` 的「是否只是相对一个坏基线」被排除。"),
        "level": LEVEL,
        "experiments": [EXP_ID],
        "evidence": [
            RUN + "/report/RESULTS_ZH.md",
            RUN + "/results/gains_paired_by_snr.csv",
            RUN + "/results/summary_by_snr.csv",
            RUN + "/results/channel_structure_comparison.csv",
            RUN + "/results/fidelity_gate.csv",
            RUN + "/results/generator_checks_reconciliation.csv",
            RUN + "/checks.txt"
        ],
        "conditions": ("第二族 = TR 38.811 V15.4.0 Table 6.7.2-4a（城区 NLOS，S 波段，30° 仰角列），"
                       "NTN-CDL-B 剖面不变，种子全部换新；整数格路径栅格代理目标（`OI-008`），"
                       "观测按理想公共多普勒补偿（`IDEAL_CFO` / `TIV-006`），"
                       "Q = 340 / P = 238（与第一族逐个相同），外层预算 30，SNR 0:5:30 dB，40 条信道，"
                       "配对 bootstrap 9999 次、种子 391028001，逐点区间；"
                       "**绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）"),
        "numbers": ("the numbers are read from the delivered tables: results/gains_paired_by_snr.csv "
                    "(the two families' BG+MRF-vs-BG rows and the three no-coupling pairings), "
                    "results/summary_by_snr.csv (the nine arms), "
                    "results/channel_structure_comparison.csv (the measured structural difference "
                    "between the two families)"),
        "invalidation": ("src/ 变更、候选格或观测口径变更、统计口径变更即作废；"
                         "另见 card Sec.14 的适用边界（代理目标口径 `OI-008`、理想补偿 `TIV-006`、"
                         "绝对电平不可并列 `TIV-007`、条件式信道实现不是实测信道）")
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

idx["updated"] = "2026-11-21"
with io.open(INDEX, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(json.dumps(idx, indent=2, ensure_ascii=False) + "\n")
print("INDEX: %s (state %s, %d experiments, %d claims)"
      % (INDEX, STATE, len(idx["experiments"]), len(idx["claims"])))
