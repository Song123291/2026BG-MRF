# Extract three tables directly from the TR 38.901 V18.0.0 PDF text layer.
# Nothing is copied from the 20261027 round's CSV: this is an independent
# re-extraction, and the two are compared afterwards.
import io, os, re, sys

# the PDF text layer, produced by:
#   pdftotext -table <tr_138901v180000p.pdf> full_pdf_text.txt
SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "full_pdf_text.txt")
OUT = r"<WORKTREE>\channel_tdlc_ray_doppler_20261110\tables"

with io.open(SRC, "r", encoding="utf-8", errors="replace") as f:
    lines = f.read().split("\n")

def num_tokens(s):
    """All numbers in the line, in order, keeping a leading minus sign."""
    out = []
    for m in re.finditer(r"-?\d+\.\d+|-?\d+", s):
        out.append(float(m.group(0)))
    return out

def block(start_pred, end_pred, first):
    i = first
    while i < len(lines) and not start_pred(lines[i]):
        i += 1
    assert i < len(lines), "start marker not found"
    j = i
    body = []
    while j < len(lines) and not end_pred(lines[j]):
        body.append(lines[j])
        j += 1
    return i, j, body

# ---------------------------------------------------------------- Table 7.7.1-3
i0, i1, body = block(lambda s: "Table 7.7.1-3. CDL-C" in s,
                      lambda s: "Table 7.7.1-4" in s or "Per-Cluster Parameters" in s,
                      0)
cdlc_rows = []
for ln in body:
    toks = ln.split()
    if len(toks) < 7:
        continue
    if not toks[0].isdigit():
        continue
    vals = num_tokens(ln)
    if len(vals) != 7:
        raise SystemExit("CDL-C row has %d numbers: %r" % (len(vals), ln))
    cdlc_rows.append(vals)
if len(cdlc_rows) != 24:
    raise SystemExit("CDL-C rows: %d" % len(cdlc_rows))

# per-cluster parameter row (cASD, cASA, cZSD, cZSA, XPR).  It must be the
# one INSIDE the CDL-C block: the earlier CDL-A table carries the same
# heading text, so searching from the top of the file picks the wrong one.
percl = None
j = i0
while j < len(lines):
    if "Value" in lines[j]:
        v = num_tokens(lines[j])
        if len(v) == 5:
            percl = v
            break
    j += 1
if percl is None:
    raise SystemExit("per-cluster parameter row not found inside the CDL-C block")

with io.open(os.path.join(OUT, "pdf_extract_cdlc.txt"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines[i0:i1 + 1]))

with io.open(os.path.join(OUT, "ray_cdlc_table.csv"), "w", encoding="utf-8", newline="\n") as f:
    f.write("cluster_index,normalized_delay,power_db,aod_deg,aoa_deg,zod_deg,zoa_deg,"
            "c_asd_deg,c_asa_deg,c_zsd_deg,c_zsa_deg,xpr_db,source\n")
    for v in cdlc_rows:
        f.write("%d,%g,%g,%g,%g,%g,%g,%g,%g,%g,%g,%g,%s\n" % (
            int(v[0]), v[1], v[2], v[3], v[4], v[5], v[6],
            percl[0], percl[1], percl[2], percl[3], percl[4],
            "ETSI TR 138 901 V18.0.0 (2024-05) Table 7.7.1-3"))

# ---------------------------------------------------------------- Table 7.7.2-3
i0, i1, body = block(lambda s: "Table  7.7.2-3. TDL-C" in s,
                      lambda s: "Table  7.7.2-4" in s or "7.7.2-4" in s,
                      0)
tdlc_rows = []
for ln in body:
    toks = ln.split()
    if len(toks) < 4 or not toks[0].isdigit():
        continue
    vals = num_tokens(ln)
    if len(vals) != 3:
        raise SystemExit("TDL-C row has %d numbers: %r" % (len(vals), ln))
    tdlc_rows.append(vals)
if len(tdlc_rows) != 24:
    raise SystemExit("TDL-C rows: %d" % len(tdlc_rows))

with io.open(os.path.join(OUT, "pdf_extract_tdlc.txt"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines[i0:i1 + 1]))

with io.open(os.path.join(OUT, "ray_tdlc_table.csv"), "w", encoding="utf-8", newline="\n") as f:
    f.write("tap_index,normalized_delay,power_db,source\n")
    for v in tdlc_rows:
        f.write("%d,%g,%g,%s\n" % (int(v[0]), v[1], v[2],
            "ETSI TR 138 901 V18.0.0 (2024-05) Table 7.7.2-3"))

# ---------------------------------------------------------------- Table 7.5-3
i0, i1, body = block(lambda s: "7.5-3:  Ray  offset angles" in s,
                      lambda s: "The generation of AOD" in s,
                      0)
off_rows = []
for ln in body:
    m = re.search(r"(\d+)\s*,\s*(\d+)", ln)
    if not m:
        continue
    vals = num_tokens(ln)
    if not vals:
        continue
    off_rows.append((int(m.group(1)), int(m.group(2)), vals[-1]))
if len(off_rows) != 10:
    raise SystemExit("Table 7.5-3 rows: %d" % len(off_rows))

with io.open(os.path.join(OUT, "pdf_extract_753.txt"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines[i0:i1 + 1]))

with io.open(os.path.join(OUT, "ray_offset_table.csv"), "w", encoding="utf-8", newline="\n") as f:
    f.write("ray_pair,base_magnitude_signed_pm,source\n")
    for a, b, mag in off_rows:
        f.write('"%d,%d",%.4f,%s\n' % (a, b, mag,
            "ETSI TR 138 901 V18.0.0 (2024-05) Table 7.5-3"))

print("CDL-C rows: %d, per-cluster: %s" % (len(cdlc_rows), percl))
print("TDL-C rows: %d" % len(tdlc_rows))
print("Table 7.5-3 rows: %d -> %s" % (len(off_rows), off_rows))
