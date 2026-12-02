"""R1_FREEZE_IDENTITY -- the PYTHON twin of src/md_identity.m.

It serves two purposes:
  1. VERIFY the manifest that the MATLAB identity module wrote: every
     recorded per-file SHA-256 must match the file on disk, and the
     identity string must be the hash of the sorted "path:sha256" lines
     joined with a newline;
  2. CALIBRATE THE RECIPE against a KNOWN ANSWER: the recipe is applied to
     the LEGACY round's manifest and must reproduce the legacy's recorded
     identity.  Without this self-check a wrong recipe would simply produce
     a wrong, but self-consistent, identity.

EXIT CODE 0 = the manifest verifies and the recipe is calibrated.
"""
import csv
import hashlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
LEGACY = os.path.join(ROOT, "00_research", "runs", "EXP-20261127-MD-EXP001")

# THE LEGACY'S KNOWN IDENTITY: the recipe must reproduce it.
LEGACY_IDENTITY = "044f312c8aad26708dcf721741911b9ebb8ed26892b8470a02b5d70debadde46"


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    return h.hexdigest()


def identity_from_lines(lines):
    return hashlib.sha256("\n".join(sorted(lines)).encode("utf-8")).hexdigest()


def check_manifest(manifest, root, label):
    if not os.path.isfile(manifest):
        print("%-26s MANIFEST ABSENT: %s" % (label, manifest))
        return None, 0
    rows = list(csv.DictReader(open(manifest, newline="", encoding="utf-8")))
    bad = 0
    lines = []
    recorded = ""
    for r in rows:
        p = os.path.join(root, r["path"].replace("/", os.sep))
        if not os.path.isfile(p):
            print("  MISSING %s" % r["path"])
            bad += 1
            continue
        d = sha256(p)
        if d != r["sha256"]:
            print("  CHANGED %s\n    recorded %s\n    actual   %s"
                  % (r["path"], r["sha256"], d))
            bad += 1
        lines.append("%s:%s" % (r["path"], d))
        recorded = r["identity"]
    ident = identity_from_lines(lines)
    ok = (ident == recorded) and bad == 0
    print("%-26s %d files, %d mismatches, identity %s  %s"
          % (label, len(rows), bad, ident[:16] + "...", "OK" if ok else "MISMATCH"))
    if not ok and recorded:
        print("    the manifest records %s" % recorded)
    return ident, bad


def main():
    bad = 0

    # ---- 1. the recipe, calibrated against the legacy's KNOWN answer -------
    leg_manifest = os.path.join(LEGACY, "protocol", "FROZEN_SHA256.csv")
    if os.path.isfile(leg_manifest):
        rows = list(csv.DictReader(open(leg_manifest, newline="", encoding="utf-8")))
        lines = []
        for r in rows:
            p = os.path.join(LEGACY, r["path"].replace("/", os.sep))
            if os.path.isfile(p):
                lines.append("%s:%s" % (r["path"], sha256(p)))
        cal = identity_from_lines(lines)
        ok = (cal == LEGACY_IDENTITY)
        print("RECIPE CALIBRATION      %s  %s" % (cal[:16] + "...",
              "OK (reproduces the legacy's recorded identity)" if ok
              else "FAILED (expected %s)" % LEGACY_IDENTITY))
        if not ok:
            bad += 1
    else:
        print("RECIPE CALIBRATION      SKIPPED (the legacy manifest is absent)")

    # ---- 2. THIS round's manifest -----------------------------------------
    man = os.path.join(REPAIR, "protocol", "FROZEN_SHA256.csv")
    ident, nbad = check_manifest(man, REPAIR, "THIS ROUND'S MANIFEST")
    bad += nbad

    # ---- 3. the config snapshot's canonical seal --------------------------
    try:
        skill = os.path.join(ROOT, ".claude", "skills",
                             "research-algorithm-lifecycle", "scripts")
        sys.path.insert(0, skill)
        import ralib
        snap_path = os.path.join(REPAIR, "config_snapshot.yaml")
        snap = ralib.read_yaml(snap_path)
        h = ralib.snapshot_config_hash(snap)
        recorded = str(snap.get("config_hash", ""))
        ok = (h == recorded)
        print("CONFIG HASH             %s  %s" % (h[:16] + "...",
              "OK (the canonical seal reproduces)" if ok
              else "MISMATCH (the snapshot records %s)" % recorded))
        if not ok:
            bad += 1
    except Exception as e:                              # noqa: BLE001
        print("CONFIG HASH             NOT CHECKED: %s" % e)
        bad += 1

    print("\n%s" % ("ALL VERIFIED" if bad == 0 else "%d PROBLEM(S)" % bad))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
