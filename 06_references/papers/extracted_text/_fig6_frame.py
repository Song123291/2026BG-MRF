import numpy as np
from PIL import Image

im = Image.open(r"<TMP>\p1png\p1_p6.png").convert("RGB")
a = np.asarray(im).astype(int)

# locate Fig.6 axes frame in lower half of page
reg = a[1140:2100, 230:960]
dark = (reg.max(axis=2) < 110)
cs = dark.sum(axis=0); rs = dark.sum(axis=1)
print("cols:", [(int(c)+230, int(cs[c])) for c in np.where(cs>250)[0]])
print("rows:", [(int(r)+1140, int(rs[r])) for r in np.where(rs>300)[0]])
