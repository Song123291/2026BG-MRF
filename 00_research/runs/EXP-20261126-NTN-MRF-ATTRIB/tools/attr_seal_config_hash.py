#!/usr/bin/env python
# ATTR_SEAL_CONFIG_HASH.PY -- STAMP THE **CANONICAL** CONFIG HASH INTO THE SNAPSHOT.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# WHY THIS TOOL EXISTS:
# THE PROJECT's CANONICAL DEFINITION OF THE CONFIG HASH IS
# `ralib.snapshot_config_hash(snapshot)` (THE SKILL's OWN LIBRARY): THE HASH OF
# THE **PARSED SNAPSHOT** WITH THE `config_hash` FIELD ITSELF EXCLUDED, FLATTENED
# INTO SORTED "key=value" LINES. THE PROJECT's AUDITOR (`audit_parameters.py`)
# RECOMPUTES **EXACTLY THAT** AND FAILS IF THE RECORDED VALUE DIFFERS.
#
# THIS ROUND's MATLAB FREEZER USED A **DIFFERENT** SEAL (THE SHA-256 OF THE
# SNAPSHOT **TEXT** WITH THE `config_hash:` LINE BLANKED) ⇒ THE AUDIT FAILED
# WITH "recorded ... != recomputed ...". THE FREEZER NO LONGER WRITES THE
# SNAPSHOT; THIS TOOL DOES, AND IT WRITES THE **CANONICAL** VALUE.
#
# IDEMPOTENT: THE HASH EXCLUDES THE `config_hash` FIELD, SO STAMPING IT TWICE
# LEAVES THE SAME BYTES (THE PROJECT's "FREEZE TWICE" RULE).
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
SKILL = os.path.join(ROOT, ".claude", "skills", "research-algorithm-lifecycle", "scripts")
sys.path.insert(0, SKILL)

import ralib  # noqa: E402

CONFIG_HASH_RE = re.compile(r"^(config_hash\s*:).*$", re.MULTILINE)
SNAP = os.path.join(ROOT, "00_research", "runs", "EXP-20261126-NTN-MRF-ATTRIB",
                    "config_snapshot.yaml")

if not os.path.exists(SNAP):
    sys.exit("the snapshot is missing: %s" % SNAP)

snap = ralib.read_yaml(SNAP)
h = ralib.snapshot_config_hash(snap)

with io.open(SNAP, encoding="utf-8", newline="") as fh:
    text = fh.read()
if CONFIG_HASH_RE.search(text):
    text = CONFIG_HASH_RE.sub(lambda m: "%s %s" % (m.group(1), h), text, count=1)
else:
    text = text.rstrip("\n") + "\nconfig_hash: %s\n" % h
with io.open(SNAP, "w", encoding="utf-8", newline="") as fh:
    fh.write(text)

# THE SEAL MUST BE **REPRODUCIBLE**: RECOMPUTE IT FROM THE WRITTEN FILE.
again = ralib.snapshot_config_hash(ralib.read_yaml(SNAP))
if again != h:
    sys.exit("the seal is NOT reproducible: %s != %s" % (h, again))
print("CONFIG HASH: %s (canonical; the snapshot is sealed and the seal reproduces)" % h)
