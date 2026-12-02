"""R5_REGISTER -- register the repair round in the research archive.

IT UPDATES:
  00_research/INDEX.json             the structured source of truth (the
                                     `experiments` list gets one entry)
  00_research/EXPERIMENT_REGISTRY.md  the human-readable view (the entry is
                                     appended at the <!-- new-experiments -->
                                     marker)

IT DOES NOT TOUCH the round's own directory, and it refuses to write an
entry whose id already exists (a registration is never overwritten silently).

THE STATUS IS **EXECUTED**, NOT VERIFIED: the run completed with zero failed
rows, but THREE of the ORIGINAL acceptance gates fail (E3-G1, E4-G2 and the
memory resource gate), so the round cannot claim VERIFIED.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
RESEARCH = os.path.join(ROOT, "00_research")
EXP_ID = "EXP-20261128-MD-EXP001-REPAIR"

ENTRY = {
    "id": EXP_ID,
    "title": "MD-EXP-001 的 P1 整改收口：按原判据重判旧轮 + 修复实现 + 单核正式执行",
    "state": "EXECUTED",
    "baseline": "ALG-MD-EXP001-REPAIR-v1.0",
    "card": "00_research/runs/%s/card.md" % EXP_ID,
    "run_dir": "00_research/runs/%s" % EXP_ID,
    "config_snapshot": "00_research/runs/%s/config_snapshot.yaml" % EXP_ID,
    "code_dir": "00_research/runs/%s/src (this round's OWN src: the legacy round's "
                "35 .m files vendored bit-identically plus the repair round's "
                "changes)" % EXP_ID,
    "purpose": "把 MD-EXP-001 的 P1 从「自报 59/59 全绿」改造成「按原判据逐条、"
               "可复算、独立可判」的整改轮：逐条记录并重判旧轮相对原判据的 14 条偏离；"
               "修复判据范围、标度、鉴别力盲区、CSV 精度、身份分组、单核与内存口径；"
               "补齐 V1-V8；冻结完整身份后单核正式执行。",
    "hypothesis": "H(a) 旧轮相对原判据的偏离可逐条查清并如实重判（预期存在失败）；"
                  "H(b) 固定逐节点边际时耦合仍单调改变邻接统计量；"
                  "H(c) 固定 beta 时 h -> E_p[t] 是 (0,1)^16 上的双射，"
                  "故自由边际参数化与联合学习是同一分布族的不同坐标、"
                  "而固定边际是 2 维子模型；"
                  "H(d) 超出原 1e-5 容差的两条有限差分是 O(eps^2) 截断而非求解失败。",
    "authorization": "CONFIRM",
    "dependencies": ["EXP-20261127-MD-EXP001", "EXP-20261126-NTN-MRF-ATTRIB"],
    "claims": [],
    "evidence": {
        "acceptance_criteria": "00_research/runs/%s/protocol/ACCEPTANCE_ORIGINAL.md "
                               "(the P0 audit's own criteria, extracted verbatim)" % EXP_ID,
        "code_version": "00_research/runs/%s/protocol/FROZEN_SHA256.csv" % EXP_ID,
        "parameters": "00_research/runs/%s/parameters.csv" % EXP_ID,
        "results": "00_research/runs/%s/results" % EXP_ID,
        "acceptance_verdict": "00_research/runs/%s/checks_original.txt + "
                              "checks_diagnostic.txt + checks.txt" % EXP_ID,
        "independent_recheck": "00_research/runs/%s/evidence/checks_python.txt "
                               "(the second implementation)" % EXP_ID,
        "mutation_test": "00_research/runs/%s/evidence/mutation_test.txt" % EXP_ID,
        "legacy_rejudgement": "00_research/runs/%s/evidence/legacy_strict_verdict.txt"
                              % EXP_ID,
        "deviations": "00_research/runs/%s/report/PROTOCOL_DEVIATIONS.md" % EXP_ID,
        "report": "00_research/runs/%s/report/REPORT_ZH.md" % EXP_ID,
        "v_closeout": "00_research/runs/%s/report/V1_V8_CLOSEOUT.md" % EXP_ID,
        "p2_decision": "00_research/runs/%s/report/P2_DECISION.md" % EXP_ID,
    },
    "history": [
        {"from": None, "to": "PLANNED", "date": "2026-11-28",
         "note": "the task card is drafted and the acceptance protocol is extracted "
                 "verbatim from the P0 audit report"},
        {"from": "PLANNED", "to": "IN_PROGRESS", "date": "2026-11-28",
         "note": "R0: the legacy round is re-judged under the ORIGINAL criteria "
                 "(30 PASS / 6 FAIL / 2 NOT_DISCHARGED) and the fourteen "
                 "deviations are recorded"},
        {"from": "IN_PROGRESS", "to": "IMPLEMENTED", "date": "2026-11-28",
         "note": "R1/R2: the implementation is repaired (the per-column CSV "
                 "format, the per-fit record, the non-optimum-point score check, "
                 "the global-bijection certificate, the identity grouping, the "
                 "seed declaration) and the full identity is frozen"},
        {"from": "IMPLEMENTED", "to": "EXECUTED", "date": "2026-11-28",
         "note": "R4: the formal single-core run completes with zero failed rows "
                 "(91.4 s of compute, 101.4 s with the figures, the process peak "
                 "working set 1.82 GB) and the verdict is delivered: 82 checks, "
                 "79 PASS, 3 FAIL, all_pass = false"},
    ],
    "notes": "THE ROUND IS **EXECUTED**, NOT VERIFIED: three of the ORIGINAL gates "
             "fail and are reported as failures, not worked around. The failures "
             "are (i) E3-G1, whose literal per-combination 1e-5 tolerance is "
             "mathematically unreachable at eps = 1e-2 (diagnosed as the O(eps^2) "
             "truncation of the central difference), (ii) E4-G2, whose absolute "
             "1e-8 threshold on the RAW score is not scale-invariant (the score "
             "grows linearly with N), and (iii) the memory resource gate, because "
             "an EMPTY MATLAB process on this machine already peaks at 1.06 GB "
             "against a 300 MB budget. The revisions are filed as a versioned "
             "PROPOSED draft and do NOT apply retroactively.",
}


def main():
    idx_path = os.path.join(RESEARCH, "INDEX.json")
    with open(idx_path, encoding="utf-8") as f:
        idx = json.load(f)
    exps = idx.setdefault("experiments", [])
    if any(e.get("id") == EXP_ID for e in exps):
        print("the experiment is ALREADY registered: %s" % EXP_ID)
        return 1
    exps.append(ENTRY)
    with open(idx_path, "w", encoding="utf-8") as f:
        json.dump(idx, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print("INDEX.json: registered %s (state %s)" % (EXP_ID, ENTRY["state"]))

    # ---- the human-readable registry -----------------------------------
    reg_path = os.path.join(RESEARCH, "EXPERIMENT_REGISTRY.md")
    txt = open(reg_path, encoding="utf-8").read()
    marker = "<!-- new-experiments -->"
    line = ("| `%s` | %s | **%s** | `%s` | CONFIRM | （原判据 33 项中 31 项通过；"
            "E3-G1 与 E4-G2 与内存资源门如实记 FAIL） | [card](runs/%s/card.md) |\n"
            % (EXP_ID, ENTRY["title"], ENTRY["state"], ENTRY["baseline"], EXP_ID))
    if EXP_ID in txt:
        print("EXPERIMENT_REGISTRY.md: already present")
    else:
        if marker not in txt:
            print("the marker is absent; the registry was NOT touched")
            return 1
        txt = txt.replace(marker, marker + "\n" + line, 1)
        with open(reg_path, "w", encoding="utf-8", newline="") as f:
            f.write(txt)
        print("EXPERIMENT_REGISTRY.md: appended the entry")
    return 0


if __name__ == "__main__":
    sys.exit(main())
