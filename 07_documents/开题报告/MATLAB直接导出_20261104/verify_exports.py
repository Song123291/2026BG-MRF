"""Inspect direct MATLAB exports and render PDFs for visual quality checks."""
from pathlib import Path
import concurrent.futures
import json
import math
import re
import subprocess

from PIL import Image, ImageDraw, ImageFont
from pypdf import PdfReader

BASE = Path(__file__).resolve().parent
QA = BASE / "QA"
QA.mkdir(exist_ok=True)
POPPLER = Path(r"<USER>\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\poppler\Library\bin")
records = json.loads((BASE / "export_manifest.json").read_text(encoding="utf-8"))
assert len(records) == 14


def inspect(record):
    pdf = Path(record["pdf"])
    png = Path(record["png"])
    eps = Path(record["eps"])
    reader = PdfReader(pdf)
    assert len(reader.pages) == 1
    page = reader.pages[0]
    assert float(page.mediabox.width) > 100
    assert float(page.mediabox.height) > 100
    text = page.extract_text() or ""
    if record["pdf_content_type"] == "vector":
        assert "TDL-C" in text, f"PDF title missing: {pdf}"
        assert "#" not in text, f"Substituted title glyphs in {pdf}"
        assert "信道" in text, f"Chinese title missing: {pdf}"
    if record["category"].startswith("NMSE"):
        assert "NMSE" in text
        for label in ["GMD-GAMP-SBL", "UAMP-PC-SBL", "UAMP-HB-VBI", "UAMP-NIG-SBL"]:
            assert label in text, f"Legend missing: {label} in {pdf}"
    with Image.open(png) as image:
        dpi = image.info.get("dpi")
        assert dpi and min(dpi) >= 599, (png, dpi)
        assert image.width >= 3000 and image.height >= 2000
        png_size = list(image.size)
    eps_text = eps.read_text(encoding="latin-1")
    assert eps_text.startswith("%!PS-Adobe-3.0 EPSF-3.0")
    boxes = re.findall(r"%%BoundingBox:\s*(-?\d+)\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)", eps_text)
    assert boxes
    x0, y0, x1, y1 = map(int, boxes[-1])
    assert x1 > x0 and y1 > y0
    assert "MATLAB" in eps_text[:1000]
    prefix = QA / f"page_{record['page']:02d}"
    proc = subprocess.run(
        [str(POPPLER / "pdftoppm.exe"), "-singlefile", "-r", "120", "-png", str(pdf), str(prefix)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    assert proc.returncode == 0, proc.stderr
    with Image.open(prefix.with_suffix(".png")) as rendered:
        rendered_size = list(rendered.size)
    return dict(page=record["page"], name=record["name"], png_dpi=list(dpi),
                png_size=png_size, pdf_pages=1,
                pdf_size_points=[float(page.mediabox.width), float(page.mediabox.height)],
                pdf_text_ok=True, pdf_image_objects=len(list(page.images)),
                eps_header_and_box_ok=True, rendered_pdf_size=rendered_size,
                poppler_messages=proc.stderr.strip(), data_unchanged=record["data_unchanged"])


with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    checked = list(pool.map(inspect, records))

combined = PdfReader(BASE / "全部图件.pdf")
assert len(combined.pages) == 14
for index, page in enumerate(combined.pages):
    if records[index]["pdf_content_type"] == "vector":
        assert "TDL-C" in (page.extract_text() or ""), index

# These contact sheets are internal QA previews of PDF renders, not deliverables.
font = ImageFont.truetype(r"C:\Windows\Fonts\msyh.ttc", 18)
for sheet_num, subset in enumerate([checked[:5], checked[5:]], 1):
    columns = 2 if sheet_num == 1 else 3
    cell_w, cell_h = 760, 530
    sheet = Image.new("RGB", (columns * cell_w, math.ceil(len(subset) / columns) * cell_h), "#e5e7eb")
    draw = ImageDraw.Draw(sheet)
    for i, item in enumerate(subset):
        x, y = (i % columns) * cell_w, (i // columns) * cell_h
        with Image.open(QA / f"page_{item['page']:02d}.png") as image:
            image = image.convert("RGB")
            image.thumbnail((cell_w - 20, cell_h - 40), Image.Resampling.LANCZOS)
            sheet.paste(image, (x + (cell_w - image.width) // 2, y + 30))
        draw.text((x + 10, y + 5), f"{item['page']:02d}  {item['name']}", font=font, fill="black")
    sheet.save(QA / f"contact_{sheet_num}.png")

result = dict(png_count=14, pdf_count=15, eps_count=14,
              combined_pdf_pages=len(combined.pages), all_png_dpi_at_least_599=True,
              checks=checked)
(BASE / "quality_checks.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
print(json.dumps({"png": 14, "pdf": 15, "eps": 14,
                  "combined_pdf_pages": 14, "png_dpi": checked[0]["png_dpi"],
                  "all_pdf_text_checks": True,
                  "pdf_image_objects_by_page": [p["pdf_image_objects"] for p in checked]}, ensure_ascii=False))
