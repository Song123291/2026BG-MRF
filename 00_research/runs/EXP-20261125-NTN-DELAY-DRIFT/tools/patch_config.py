"""Patch the round config with the probe-derived tolerance fields.

The tolerances are NUMERICAL properties of the chosen interpolation, not
performance targets: they come from the non-ideality of the Kaiser-sinc
kernel's phase response, which was measured by the analytic suite.
"""
import json
from collections import OrderedDict

P = r"<WORKTREE>/00_research/runs/EXP-20261125-NTN-DELAY-DRIFT/protocol/CONFIG_DRIFT.json"

with open(P, encoding="utf-8") as fh:
    d = json.load(fh, object_pairs_hook=OrderedDict)

t = d["tolerances"]
t["drift_presence_rel"] = 1e-4
t["drift_presence_rel_note"] = (
    "The measured non-ideality of the Kaiser-sinc kernel's phase response: the "
    "checker's analytic reference is exact only for an ideal bandlimited kernel, "
    "so the tolerance is the kernel's own phase bias, NOT a performance target. "
    "Measured: 2.36e-05 relative on the DRIFT_PRESENT checker. The fault that "
    "the checker must catch sits at 1.0 relative, i.e. 4e4 times the tolerance."
)
t["drift_sign_rel"] = 1e-4
t["drift_sign_rel_note"] = "The same kernel phase bias, for the sign-sweep magnitude check."
t["_status"] = (
    "The analytic tolerances are FINAL (they are numerical properties of the "
    "interpolation, measured by the analytic suite). Any remaining tolerance "
    "is filled by the development probes and then frozen in config_snapshot.yaml "
    "before the formal diagnostic runs. A tolerance may NOT be chosen from a "
    "hoped-for performance conclusion."
)

with open(P, "w", encoding="utf-8", newline="\n") as fh:
    json.dump(d, fh, ensure_ascii=False, indent=2)
    fh.write("\n")

print("patched:", P)
print("tolerance keys:", list(t.keys()))
