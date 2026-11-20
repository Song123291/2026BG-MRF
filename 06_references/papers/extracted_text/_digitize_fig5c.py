import numpy as np
from PIL import Image

im = Image.open(r"<TMP>\p1png\p1_p6.png").convert("RGB")
a = np.asarray(im).astype(int)

# plot box for Fig.5 (verified against the zoomed render)
X0, X1 = 340, 937      # SNR 0 .. 30
Y0, Y1 = 548, 1024     # NMSE 5 .. -30
W, H = X1 - X0, Y1 - Y0

box = a[Y0:Y1 + 1, X0:X1 + 1]
bh, bw, _ = box.shape

r, g, b = box[:, :, 0], box[:, :, 1], box[:, :, 2]
mx = np.max(box, axis=2); mn = np.min(box, axis=2)
sat = (mx - mn) > 60
notblack = mx > 60

# legend box occupies upper-right of the axes -> mask it out
legend_mask = np.zeros((bh, bw), bool)
legend_mask[0:150, bw - 340:bw] = True

# collect saturated pixels, group by hue
pix = box[sat & ~legend_mask]
hsv = None
def rgb2h(r, g, b):
    r, g, b = r / 255.0, g / 255.0, b / 255.0
    mx, mn = max(r, g, b), min(r, g, b)
    d = mx - mn
    if d == 0: h = 0.0
    elif mx == r: h = (60 * ((g - b) / d) + 360) % 360
    elif mx == g: h = (60 * ((b - r) / d) + 120) % 360
    else: h = (60 * ((r - g) / d) + 240) % 360
    return h

defs = {
    "OMP blue":     (200, 220),
    "VBI red":      (5, 30),
    "OffSBL yellow":(35, 55),
    "TurboCS purple":(270, 300),
    "TurboVBI green":(70, 140),
}
masks = {}
for name, (hlo, hhi) in defs.items():
    m = np.zeros((bh, bw), bool)
    idx = np.nonzero(sat & ~legend_mask)
    for yy, xx in zip(idx[0], idx[1]):
        hh = rgb2h(*box[yy, xx])
        if hlo <= hh <= hhi:
            m[yy, xx] = True
    masks[name] = m

SNRS = [0, 5, 10, 15, 20, 25, 30]
print(f"{'method':16s}" + "".join(f"{s:>8d}" for s in SNRS))
res = {}
for name, m in masks.items():
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        print(name, "NOT FOUND"); continue
    row = []
    for s in SNRS:
        xc = (s / 30.0) * bw
        sel = np.abs(xs - xc) < 9
        if sel.sum() < 2:
            row.append(None); continue
        yv = ys[sel]
        row.append(float(np.median(yv)))
    res[name] = row

for name, row in res.items():
    vals = []
    for s, yv in zip(SNRS, row):
        if yv is None: vals.append("   n/a"); continue
        nmse = 5.0 - (yv / bh) * 35.0
        vals.append(f"{nmse:8.2f}")
    print(f"{name:16s}" + "".join(vals))

# pairwise gaps vs Turbo-VBI at each SNR
base = res.get("TurboVBI green")
print("\nGain of Turbo-VBI over others (positive = Turbo-VBI better), dB:")
for name, row in res.items():
    if name.startswith("TurboVBI"): continue
    gaps = []
    for s, yv, yb in zip(SNRS, row, base):
        if yv is None or yb is None: gaps.append("   n/a"); continue
        nm_v = 5.0 - (yv / bh) * 35.0
        nm_b = 5.0 - (yb / bh) * 35.0
        gaps.append(f"{nm_b - nm_v:8.2f}")
    print(f"  vs {name:16s}" + "".join(gaps))
