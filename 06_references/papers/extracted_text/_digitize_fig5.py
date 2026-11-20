import sys
from PIL import Image

src = r"<TMP>\p1png\p1_p6.png"
im = Image.open(src).convert("RGB")
print("size", im.size)

# crop region around Fig.5 and Fig.6 (original 2200x2847 coords)
for name, box in [("fig5", (230, 470, 960, 1070)), ("fig6", (230, 1090, 960, 1650))]:
    c = im.crop(box)
    c = c.resize((c.width * 3, c.height * 3), Image.LANCZOS)
    out = rf"<TMP>\p1png\{name}_zoom.png"
    c.save(out)
    print(name, box, "->", c.size, out)
