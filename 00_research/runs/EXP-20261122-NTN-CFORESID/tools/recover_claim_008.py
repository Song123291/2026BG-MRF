#!/usr/bin/env python
# RECOVER_CLAIM_008.PY -- RESTORE THE FAIRNESS-AUDIT's CLM-NTN-008.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python recover_claim_008.py
#
# WHAT HAPPENED (AND WHY THIS FILE EXISTS)
# ------------------------------------------
# THIS ROUND'S FIRST DRAFT OF ITS OWN CLAIM USED THE ID **CLM-NTN-008**,
# WHICH WAS **ALREADY TAKEN** BY `EXP-20261121-NTN-FAIRNESS-AUDIT`. THE
# UPSERT PATTERN OF `register_round.py` / `write_ledger.py` **REPLACES** AN
# ENTRY THAT HAS THE SAME ID, SO THE FAIRNESS AUDIT's CLAIM WAS OVERWRITTEN
# IN `00_research/INDEX.json` AND IN `00_research/VERIFICATION_LEDGER.md`.
#
# THE ORIGINAL TEXT IS NOT LOST: THE FAIRNESS AUDIT ROUND KEPT IT AT
#   00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/evidence/CLM_NTN_008.md
# (THE ROUND's OWN PRE-REGISTRATION ARTEFACT).
#
# THIS SCRIPT RESTORES IT **BYTE-FOR-BYTE** IN THE LEDGER AND REBUILDS ITS
# INDEX ENTRY FROM THE SAME SOURCE. IT IS IDEMPOTENT.
#
# THIS ROUND's OWN CLAIM IS RENUMBERED TO **CLM-NTN-010** (the next free id).
import io
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
LEDGER = os.path.join(ROOT, "00_research", "VERIFICATION_LEDGER.md")
INDEX = os.path.join(ROOT, "00_research", "INDEX.json")
EVID = os.path.join(ROOT, "00_research", "runs",
                    "EXP-20261121-NTN-FAIRNESS-AUDIT", "evidence",
                    "CLM_NTN_008.md")
CLAIM_ID = "CLM-NTN-008"
OWN_EXP = "EXP-20261121-NTN-FAIRNESS-AUDIT"


def main():
    if not os.path.exists(EVID):
        sys.exit("the original claim text is missing: %s" % EVID)
    with io.open(EVID, encoding="utf-8") as fh:
        ev = fh.read()
    # THE EVIDENCE FILE STARTS WITH AN EMPTY LINE AND ENDS WITH "---".
    body = ev.strip("\n")
    if not body.startswith("## " + CLAIM_ID):
        sys.exit("the evidence file does not start with the claim heading")
    # ---- 1. THE LEDGER -------------------------------------------------
    with io.open(LEDGER, encoding="utf-8") as fh:
        led = fh.read()
    head = "## " + CLAIM_ID + " "
    if head in led:
        a = led.index(head)
        rest = led[a:]
        b = rest.find("\n## ")
        if b < 0:
            b = len(rest)
        seg = rest[:b]
        if seg.strip("\n") == body.strip("\n"):
            print("LEDGER: %s is already the original (nothing to do)" % CLAIM_ID)
        else:
            new = led[:a] + body + ("\n\n" if not body.endswith("\n") else "\n") \
                + rest[b:]
            with io.open(LEDGER, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(new)
            print("LEDGER: %s restored from the round's own evidence file" % CLAIM_ID)
    else:
        marker = "\n## 账本闭合规则"
        if marker not in led:
            sys.exit("the ledger closing section was not found")
        h, _, t = led.partition(marker)
        with io.open(LEDGER, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(h + "\n" + body + "\n" + marker + t)
        print("LEDGER: %s re-inserted from the round's own evidence file" % CLAIM_ID)

    # ---- 2. THE INDEX --------------------------------------------------
    with io.open(INDEX, encoding="utf-8-sig") as fh:
        idx = json.load(fh)
    statement = body.split("\n", 1)[0][len("## " + CLAIM_ID + " "):].strip()
    def bullet(name):
        m = re.search(r"^- \*\*" + name + r"\*\*:\s*(.*)$", body, re.M)
        return m.group(1).strip() if m else ""
    evidence_paths = re.findall(r"`([^`]+/[^`]+\.(?:csv|md|txt))`", bullet("证据"))
    claim = {
        "id": CLAIM_ID,
        "statement": statement,
        "level": "FACT_VERIFIED",
        "experiments": [OWN_EXP],
        "evidence": evidence_paths,
        "conditions": bullet("条件"),
        "numbers": bullet("逐字段公平性") + " " + bullet("机制实测"),
        "invalidation": bullet("失效条件"),
    }
    claims = idx["claims"]
    hit = None
    for i, c in enumerate(claims):
        if c.get("id") == CLAIM_ID:
            hit = i
            break
    if hit is None:
        claims.append(claim)
        print("INDEX: %s re-inserted" % CLAIM_ID)
    elif claims[hit].get("experiments") == [OWN_EXP] and \
            claims[hit].get("statement") == statement:
        print("INDEX: %s is already the original (nothing to do)" % CLAIM_ID)
    else:
        claims[hit] = claim
        print("INDEX: %s restored from the round's own evidence file" % CLAIM_ID)
    # THE EXPERIMENT's OWN CLAIM LIST
    for e in idx["experiments"]:
        if e.get("id") == OWN_EXP:
            if CLAIM_ID not in (e.get("claims") or []):
                e["claims"] = sorted(set((e.get("claims") or []) + [CLAIM_ID]))
        if e.get("id") == "EXP-20261122-NTN-CFORESID":
            e["claims"] = ["CLM-NTN-010"]
    idx["updated"] = "2026-11-22"
    with io.open(INDEX, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(json.dumps(idx, indent=2, ensure_ascii=False) + "\n")
    print("INDEX: the fairness audit's claim is back; this round's claim is CLM-NTN-010")


if __name__ == "__main__":
    main()
