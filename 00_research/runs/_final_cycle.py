import csv, io, os, subprocess, sys
ROOT = r"<WORKTREE>"
SCRIPT = os.path.join(ROOT, ".claude", "skills", "research-algorithm-lifecycle", "scripts", "freeze_config.py")
PY = os.path.join(ROOT, ".btsgm_venv", "Scripts", "python.exe")
MAT = r"<MATLAB>\bin\matlab.exe"
ORDER = [("EXP-20261120-NTN-SIX-ARM", None, "run_nt6_dev('FINAL')"),
         ("EXP-20261120-NTN-SIX-ARM-CURVE", None, "run_nt6_curve('CHECKS')"),
         ("EXP-20261122-NTN-PCREL", "tools/freeze_round.py", "run_prc('CHECKS')"),
         ("EXP-20261122-NTN-PCVARIANTS", "tools/freeze_round.py", "run_pv('CHECKS')"),
         ("EXP-20261122-NTN-SECOND-FAMILY", "tools/freeze_round.py", "sf_main('CHECKS')"),
         ("EXP-20261122-NTN-CFORESID", "tools/freeze_round.py", "run_cfo('CHECKS')"),
         ("EXP-20261122-NTN-OFFGRID", "tools/freeze_round.py", "run_og('CHECKS')")]
for cycle in (1, 2):
    for EXP, wrapper, sign in ORDER:
        run = os.path.join(ROOT, "00_research", "runs", EXP)
        if wrapper:
            for _ in range(2):
                subprocess.run([PY, "-I", wrapper], cwd=run, capture_output=True, text=True)
        else:
            man = os.path.join(run, "source_sha256.csv")
            paths = [r["path"] for r in csv.DictReader(io.open(man, encoding="utf-8-sig", newline=""))]
            for _ in range(2):
                cmd = [sys.executable, "-I", SCRIPT, "--exp", EXP, "--root", ROOT, "--force"]
                for f in paths: cmd += ["--file", f]
                r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", cwd=ROOT)
                if r.returncode != 0:
                    print(EXP, "FREEZE FAILED:", (r.stdout or r.stderr)[:200]); sys.exit(1)
        subprocess.run([MAT, "-batch", "try; maxNumCompThreads(6); addpath('%s'); %s; catch e; end"
                        % (run.replace("\\", "/"), sign)], cwd=run, capture_output=True, text=True)
    print("cycle %d done" % cycle)
