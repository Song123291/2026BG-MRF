import numpy as np
from PIL import Image

im = Image.open(r"<TMP>\p1png\p1_p6.png").convert("RGB")
a = np.asarray(im).astype(int)
X0, X1 = 340, 937     # K^r_max = 1 .. 8
Y0, Y1 = 1253, 1719   # NMSE 0 .. -30
box = a[Y0:Y1 + 1, X0:X1 + 1]
bh, bw, _ = box.shape

mx = np.max(box, axis=2); mn = np.min(box, axis=2)
sat = (mx - mn) > 60
legend = np.zeros((bh, bw), bool); legend[0:200, bw - 360:bw] = True

def rgb2h(r, g, b):
    r, g, b = r/255., g/255., b/255.
    M, m = max(r,g,b), min(r,g,b); d = M - m
    if d == 0: return 0.
    if M == r: return (60*((g-b)/d)+360) % 360
    if M == g: return (60*((b-r)/d)+120) % 360
    return (60*((r-g)/d)+240) % 360

defs = {"OMP blue": (200,220), "VBI red": (5,30), "OffSBL yellow": (35,55),
        "TurboCS purple": (270,300), "TurboVBI green": (70,140)}
idx = np.nonzero(sat & ~legend)
hues = np.array([rgb2h(*box[yy,xx]) for yy,xx in zip(idx[0], idx[1])])
for name,(hlo,hhi) in defs.items():
    m = np.zeros((bh,bw),bool)
    keep = (hues>=hlo)&(hues<=hhi)
    m[idx[0][keep], idx[1][keep]] = True
    ys,xs = np.nonzero(m)
    out=[]
    for k in range(1,9):
        xc = (k-1)/7.0*bw
        sel = np.abs(xs-xc) < 9
        if sel.sum() < 2: out.append(None); continue
        nmse = -(np.median(ys[sel])/bh)*30.0
        out.append(nmse)
    print(f"{name:16s}" + "".join("     n/a" if v is None else f"{v:8.2f}" for v in out))
print("K^r_max         " + "".join(f"{k:8d}" for k in range(1,9)))
