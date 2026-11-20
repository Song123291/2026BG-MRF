import numpy as np
from PIL import Image

im = Image.open(r"<TMP>\p1png\p1_p6.png").convert("RGB")
a = np.asarray(im).astype(int)
H, W, _ = a.shape

# --- locate the Fig.5 axes frame: long straight near-black lines in region y 470..1070, x 230..960
reg = a[470:1070, 230:960]
dark = (reg.max(axis=2) < 110)
colsum = dark.sum(axis=0)
rowsum = dark.sum(axis=1)
cand_cols = np.where(colsum > 400)[0]
cand_rows = np.where(rowsum > 400)[0]
print("frame cand cols(+230):", (cand_cols + 230).tolist()[:20])
print("frame cand rows(+470):", (cand_rows + 470).tolist()[:20])

x0, x1 = 230 + cand_cols.min(), 230 + cand_cols.max()
y0, y1 = 470 + cand_rows.min(), 470 + cand_rows.max()
print("plot box:", x0, x1, y0, y1)

# --- colour prototypes (MATLAB-ish): blue, red, yellow, purple, green
targets = {
    "OMP(blue)":       (0, 114, 189),
    "VBI(red)":        (214, 39, 40),
    "OffgridSBL(yel)": (227, 189, 52),
    "TurboCS(purple)": (148, 103, 189),
    "TurboVBI(green)": (44, 160, 44),
}
# search a slightly inset box to avoid the black frame
pad = 4
box = a[y0 + pad:y1 - pad, x0 + pad:x1 - pad]
bh, bw, _ = box.shape

for name, c in targets.items():
    d = np.sqrt(((box - np.array(c)) ** 2).sum(axis=2))
    mask = d < 110
    if mask.sum() < 20:
        # try looser
        mask = d < 160
    ys, xs = np.nonzero(mask)
    if len(xs) == 0:
        print(name, "NOT FOUND")
        continue
    # x axis: SNR 0..30 ; y axis: NMSE 5..-30
    # NOTE limits assumed = axes box edges; verify against tick marks later
    snr = (xs / bw) * 30.0
    nmse = 5.0 - (ys / bh) * 35.0
    print(f"\n{name}: {len(xs)} px")
    for s in range(0, 31, 5):
        sel = np.abs(snr - s) < 0.9
        if sel.sum() >= 2:
            # marker centroid: take median of the cluster near this x
            yv = nmse[sel]
            # markers are thick; use median of the middle band
            print(f"   SNR={s:2d}  n={sel.sum():3d}  NMSE median={np.median(yv):7.2f}  min={yv.min():7.2f} max={yv.max():7.2f}")
