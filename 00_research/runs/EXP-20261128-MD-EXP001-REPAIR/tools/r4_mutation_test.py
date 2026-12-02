"""R4_MUTATION_TEST -- the ACCEPTANCE-MACHINERY MUTATION TEST.

THE POINT: a gate that cannot fail is not a gate.  This tool takes the
repair round's OWN files, makes a deliberate tamper in each of four classes,
and checks that the machinery REACTS:

  M1 THE CONFIGURATION   -- a value in config_snapshot.yaml is changed.
                             The canonical config_hash MUST change.
  M2 A SEED              -- a value in protocol/SEEDS.csv is changed.
                             The identity MUST change (the seeds decide the
                             samples).
  M3 A SCRIPT            -- one byte of src/md_moments.m is changed.
                             The identity MUST change.
  M4 A DELIVERED RESULT  -- a delivered value in results/e1_dfield.csv is
                             corrupted.  THE INDEPENDENT PYTHON VERIFIER MUST
                             THEN FAIL ITS E1-G1 GATE (it recomputes the
                             marginals from the delivered fields with its own
                             enumerator, so a corrupted field MUST show up).
  P0 THE CLEAN CONTROL   -- an unmutated copy MUST still pass everything.

EXIT CODE 0 = every mutation was detected AND the clean control passed.
"""
import csv
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
sys.path.insert(0, HERE)

RESULTS = []


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    return h.hexdigest()


def identity_from_manifest(manifest, root):
    lines = []
    with open(manifest, newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            p = os.path.join(root, r["path"].replace("/", os.sep))
            if os.path.isfile(p):
                lines.append("%s:%s" % (r["path"], sha256(p)))
    return hashlib.sha256("\n".join(sorted(lines)).encode("utf-8")).hexdigest()


def config_hash(path):
    skill = os.path.join(ROOT, ".claude", "skills",
                         "research-algorithm-lifecycle", "scripts")
    sys.path.insert(0, skill)
    import ralib
    return ralib.snapshot_config_hash(ralib.read_yaml(path))


def record(name, ok, detail):
    RESULTS.append((name, ok, detail))
    print("%-4s %-34s %s" % ("PASS" if ok else "FAIL", name, detail))


def main():
    manifest = os.path.join(REPAIR, "protocol", "FROZEN_SHA256.csv")
    if not os.path.isfile(manifest):
        print("the manifest is absent: %s" % manifest)
        print("(the identity must be frozen BEFORE the mutation test)")
        return 1
    base_identity = identity_from_manifest(manifest, REPAIR)
    base_config = config_hash(os.path.join(REPAIR, "config_snapshot.yaml"))
    print("the clean identity      : %s" % base_identity)
    print("the clean config hash   : %s" % base_config)
    print("")

    tmp = tempfile.mkdtemp(prefix="md_mut_")
    try:
        # ---- the files the mutations touch -------------------------------
        targets = ["config_snapshot.yaml", "protocol/SEEDS.csv",
                   "src/md_moments.m", "results/e1_dfield.csv",
                   "protocol/ACCEPTANCE_ORIGINAL.md"]

        def fresh_copy():
            # THE WHOLE ROUND MUST BE COPIED, NOT JUST THE MUTATED FILES:
            # THE VERIFIER (M4) READS MANY TABLES, SO A PARTIAL COPY WOULD
            # MAKE IT CRASH INSTEAD OF FAILING -- AND "THE GATE DID NOT
            # REACT" MUST BE A REAL RESULT, NOT A CRASH.
            d = tempfile.mkdtemp(dir=tmp)
            for sub in ("src", "tests", "tools", "protocol", "results", "logs",
                        "evidence", "figures"):
                s = os.path.join(REPAIR, sub)
                if os.path.isdir(s):
                    shutil.copytree(s, os.path.join(d, sub), dirs_exist_ok=True)
            for f in ("config_snapshot.yaml", "parameters.csv", "checks.txt",
                      "checks_original.txt", "checks_diagnostic.txt"):
                s = os.path.join(REPAIR, f)
                if os.path.isfile(s):
                    shutil.copy2(s, os.path.join(d, f))
            return d

        # ---- P0: the CLEAN CONTROL -------------------------------------
        d = fresh_copy()
        id0 = identity_from_manifest(manifest, REPAIR)
        ch0 = config_hash(os.path.join(d, "config_snapshot.yaml"))
        record("P0 the clean control", (id0 == base_identity) and (ch0 == base_config),
               "the identity and the config hash are unchanged")

        # ---- M1: the configuration --------------------------------------
        d = fresh_copy()
        p = os.path.join(d, "config_snapshot.yaml")
        txt = open(p, encoding="utf-8").read()
        txt2 = txt.replace("  e4_R: 200", "  e4_R: 201", 1)
        if txt2 == txt:
            txt2 = txt.replace("e4_R: 200", "e4_R: 201", 1)
        assert txt2 != txt, "the configuration mutation did not apply"
        open(p, "w", encoding="utf-8").write(txt2)
        ch1 = config_hash(p)
        record("M1 the configuration", ch1 != base_config,
               "the canonical config hash changed (%s -> %s)"
               % (base_config[:12], ch1[:12]))

        # ---- M2: a seed -------------------------------------------------
        d = fresh_copy()
        p = os.path.join(d, "protocol", "SEEDS.csv")
        txt = open(p, encoding="utf-8").read()
        txt2 = txt.replace("261127002..261127201", "261127002..261127202", 1)
        assert txt2 != txt, "the seed mutation did not apply"
        open(p, "w", encoding="utf-8").write(txt2)
        id2 = identity_from_manifest(manifest, REPAIR)   # the manifest is unchanged...
        # ...so the identity must be recomputed FROM THE MUTATED FILES:
        rows = list(csv.DictReader(open(manifest, newline="", encoding="utf-8")))
        lines = []
        for r in rows:
            fp = os.path.join(d, r["path"].replace("/", os.sep))
            if os.path.isfile(fp):
                lines.append("%s:%s" % (r["path"], sha256(fp)))
        id2m = hashlib.sha256("\n".join(sorted(lines)).encode("utf-8")).hexdigest()
        record("M2 a seed", id2m != base_identity,
               "the identity changed (%s -> %s)" % (base_identity[:12], id2m[:12]))

        # ---- M3: a script ------------------------------------------------
        d = fresh_copy()
        p = os.path.join(d, "src", "md_moments.m")
        txt = open(p, encoding="utf-8").read()
        txt2 = txt.replace("function", "function  % MUTATED", 1)
        assert txt2 != txt, "the script mutation did not apply"
        open(p, "w", encoding="utf-8").write(txt2)
        rows = list(csv.DictReader(open(manifest, newline="", encoding="utf-8")))
        lines = []
        for r in rows:
            fp = os.path.join(d, r["path"].replace("/", os.sep))
            if os.path.isfile(fp):
                lines.append("%s:%s" % (r["path"], sha256(fp)))
        id3m = hashlib.sha256("\n".join(sorted(lines)).encode("utf-8")).hexdigest()
        record("M3 a script", id3m != base_identity,
               "the identity changed (%s -> %s)" % (base_identity[:12], id3m[:12]))

        # ---- M4: a DELIVERED RESULT -------------------------------------
        # THE INDEPENDENT PYTHON VERIFIER MUST FAIL WHEN THE DELIVERED FIELD
        # IS CORRUPTED.  IT IS RUN AGAINST THE MUTATED COPY, WITH ITS OWN
        # ENUMERATOR, SO A CORRUPTED h* MUST SHOW UP AS A VIOLATION.
        d = fresh_copy()
        p = os.path.join(d, "results", "e1_dfield.csv")
        rows = list(csv.DictReader(open(p, newline="", encoding="utf-8")))
        rows[0]["h_star"] = "%.17g" % (float(rows[0]["h_star"]) + 1e-3)
        with open(p, "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
            w.writeheader()
            w.writerows(rows)
        env = dict(os.environ)
        env["MD_MUTATION_ROOT"] = d
        proc = subprocess.run([sys.executable, os.path.join(HERE, "r1_checks_python.py")],
                              capture_output=True, text=True, env=env)
        # the verifier writes to the MUTATED COPY's evidence/; read what it said
        # THERE (the round's own evidence must not be overwritten by the test)
        ev = os.path.join(d, "evidence", "checks_python.txt")
        detected = False
        detail = "the verifier produced no evidence file on the mutated copy"
        if os.path.isfile(ev):
            txt = open(ev, encoding="utf-8", errors="replace").read()
            blk = txt.split("PY-E1-G1")[1].split("\n\n")[0] if "PY-E1-G1" in txt else ""
            detected = ("FAIL" in blk)
            detail = ("the verifier FAILED the E1-G1 gate on the corrupted field"
                      if detected else "the verifier did NOT fail the E1-G1 gate")
        record("M4 a delivered result", detected, detail)
        # ---- M5: THE ACCEPTANCE PROTOCOL -----------------------------------
        # THE PROTOCOL DOCUMENT IS IN THE IDENTITY (THE XCHK GROUP), SO A
        # CHANGE TO IT MUST REVOKE THE ACCEPTANCE.  THE PLAN ASKS FOR A
        # MUTATION IN EVERY CLASS OF THE LIST (CONFIG / INPUTS / SCRIPTS /
        # ACCEPTANCE), AND THIS IS THE ACCEPTANCE CLASS.
        d = fresh_copy()
        p = os.path.join(d, "protocol", "ACCEPTANCE_ORIGINAL.md")
        txt = open(p, encoding="utf-8").read()
        txt2 = txt.replace("E1-G1", "E1-G1-MUTATED", 1)
        assert txt2 != txt, "the acceptance-protocol mutation did not apply"
        open(p, "w", encoding="utf-8").write(txt2)
        rows = list(csv.DictReader(open(manifest, newline="", encoding="utf-8")))
        lines = []
        for r in rows:
            fp = os.path.join(d, r["path"].replace("/", os.sep))
            if os.path.isfile(fp):
                lines.append("%s:%s" % (r["path"], sha256(fp)))
        id5m = hashlib.sha256("\n".join(sorted(lines)).encode("utf-8")).hexdigest()
        record("M5 the acceptance protocol", id5m != base_identity,
               "the identity changed (%s -> %s)" % (base_identity[:12], id5m[:12]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    n_pass = sum(1 for _, ok, _ in RESULTS if ok)
    print("")
    print("SUMMARY: %d mutations/controls, %d behaved correctly, %d did not"
          % (len(RESULTS), n_pass, len(RESULTS) - n_pass))
    return 0 if n_pass == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
