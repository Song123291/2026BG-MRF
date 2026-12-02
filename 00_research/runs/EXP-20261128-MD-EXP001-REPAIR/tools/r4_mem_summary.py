"""R4_MEM_SUMMARY -- aggregate the external memory monitor's raw samples into
logs/mem_summary.csv, the file the RESOURCE GATE (R2-MEMORY) reads.

THE THREE FIGURES ARE REPORTED SEPARATELY AND NEVER SUBSTITUTE FOR ONE
ANOTHER:
  (a) the PEAK WORKING SET of the whole MATLAB PROCESS -- this is what the
      300 MB gate is judged on (the P0 budget's literal wording);
  (b) the PEAK PRIVATE BYTES of the process;
  (c) the INCREMENT over the EMPTY-PROCESS BASELINE -- a DIAGNOSTIC, not
      the gate: if the baseline alone already exceeds the budget, then the
      environment and the budget are incompatible, and the gate must FAIL
      with that stated, rather than be passed by re-scoping it.
The SAMPLING INTERVAL and the sample count are reported too, so that the
reader can see how the peak was resolved.
"""
import csv
import os
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
LOGS = os.path.join(REPAIR, "logs")
SAMPLES = os.path.join(LOGS, "mem_samples.csv")
SUMMARY = os.path.join(LOGS, "mem_summary.csv")


def main():
    if not os.path.isfile(SAMPLES):
        print("the sample file is absent: %s" % SAMPLES)
        sys.exit(1)
    rows = list(csv.DictReader(open(SAMPLES, newline="", encoding="utf-8-sig")))
    by = defaultdict(list)
    for r in rows:
        by[r["phase"]].append(r)

    def stat(phase, prop, fn):
        vals = [int(float(r[prop])) for r in by.get(phase, [])]
        return fn(vals) if vals else 0

    def peak(v):
        return max(v) if v else 0

    def mean(v):
        return int(sum(v) / len(v)) if v else 0

    out = []

    def add(phase, metric, value):
        out.append([phase, metric, str(value)])

    for phase in ("baseline", "run"):
        s = by.get(phase, [])
        add(phase, "peak_working_set_bytes", stat(phase, "working_set_bytes", peak))
        add(phase, "peak_private_bytes_bytes", stat(phase, "private_bytes_bytes", peak))
        add(phase, "mean_working_set_bytes", stat(phase, "working_set_bytes", mean))
        add(phase, "n_samples", len(s))
        if s:
            add(phase, "wall_s", "%.3f" % float(s[-1]["t_s"]))
    b_peak = stat("baseline", "working_set_bytes", peak)
    r_peak = stat("run", "working_set_bytes", peak)
    add("run", "delta_peak_working_set_bytes", r_peak - b_peak)
    add("monitor", "poll_interval_ms", "500")
    add("monitor", "sample_file", "logs/mem_samples.csv")
    add("monitor", "gate_object", "the peak working set of the whole MATLAB PROCESS")
    add("monitor", "diagnostic_object", "the increment over the empty-process baseline")
    add("monitor", "note", "the gate is judged on the PROCESS figure; the increment "
        "is a DIAGNOSTIC and cannot make a failing gate pass")

    with open(SUMMARY, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["phase", "metric", "value"])
        w.writerows(out)
    print("wrote %s" % SUMMARY)
    for r in out:
        print("  %-9s %-34s %s" % (r[0], r[1], r[2]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
