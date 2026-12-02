#!/usr/bin/env python
"""MD_SEAL_CONFIG_HASH -- stamp the PROJECT's CANONICAL config hash into the
repair round's config_snapshot.yaml.

WHY THIS TOOL EXISTS (the project's own lesson, recorded in the attribution
round): the project's canonical definition of the config hash is
`ralib.snapshot_config_hash(snapshot)` -- the hash of the PARSED SNAPSHOT
with the config_hash FIELD ITSELF EXCLUDED, flattened into sorted
"key=value" lines.  The auditor (audit_parameters.py) recomputes exactly
that and FAILS if the recorded value differs.  A round that seals the
snapshot TEXT instead is using a different definition, and the audit fails
with "recorded != recomputed" even though its own seal is arguably
stricter.  SO THE SEAL MUST COME FROM THE PROJECT'S OWN FUNCTION.

THE config_hash FIELD IS EXCLUDED FROM ITSELF, SO STAMPING IT TWICE LEAVES
THE SAME BYTES (the project's "freeze twice" rule).
"""
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
SKILL = os.path.join(ROOT, ".claude", "skills", "research-algorithm-lifecycle", "scripts")
sys.path.insert(0, SKILL)

import ralib  # noqa: E402

CONFIG_HASH_RE = re.compile(r"^(config_hash\s*:).*$", re.MULTILINE)
SNAP = os.path.join(REPAIR, "config_snapshot.yaml")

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
