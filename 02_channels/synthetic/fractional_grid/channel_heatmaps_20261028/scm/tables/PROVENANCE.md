# Provenance — TR 38.901 V18.0.0 Table 7.5-6 / 7.4.1-1

Every number used by the SCM generator in this directory was taken from the
specification and is re-checkable against the text extracts listed here.
Nothing in the CSVs was typed by hand.

---

## 1. PDF (the reading copy)

| item | value |
|---|---|
| Document | **ETSI TR 138 901 V18.0.0 (2024-05)** — "3GPP TR 38.901 version 18.0.0 Release 18; Study on channel model for frequencies from 0.5 to 100 GHz" (the ETSI re-issue of 3GPP TR 38.901) |
| URL | `https://www.etsi.org/deliver/etsi_tr/138900_138999/138901/18.00.00_60/tr_138901v180000p.pdf` |
| SHA-256 | `983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa` |
| Size | 1 459 120 bytes |
| Text layer | 100 pages; **PDF page = printed page + 1** |
| Local copy | borrowed read-only from the 20261027 round: `<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf` (same SHA-256; not modified) |

### Extraction command

```
/mingw64/bin/pdftotext -f <first> -l <last> -table <pdf> <out.txt>
```

`pdftotext` is **Xpdf 4.06** (`/mingw64/bin/pdftotext`). Mode `-table`
("similar to -layout, but optimized for tables").

### Extracts in this directory

| file | PDF pages | printed | holds |
|---|---|---|---|
| `tr38901_v18_p43_table.txt` | 43 | 42 | Table 7.5-6 Part-1: LSP means/stds, cross-correlations, delay-scaling r, XPR, N, M |
| `tr38901_v18_p44_48_table.txt` | 44–48 | 43–47 | Table 7.5-6 Part-1 per-cluster block (cDS/cASD/cASA/cZSA, per-cluster shadowing, correlation distances), Part-2 (RMa, Indoor-Office), Part-3 (InF), and Tables 7.5-7…7.5-11 |
| `tr38901_v18_p29_30_table.txt` | 29–30 | 28–29 | **Table 7.4.1-1** (scenario parameters: path loss, LOS probability, **shadow-fading standard deviation**, heights) |
| `tr38901_v18_p37_40_table.txt` | 37–40 | 36–39 | Tables 7.5-2 / 7.5-4 (the C_NLOS scaling factors of the azimuth and zenith angle distributions) and 7.5-5 (intra-cluster delay spread) |
| `p44_table.txt` … `p48_table.txt` | 44–48 | 43–47 | the same pages as the combined file, one page per file (per-page extracts used by `scm_parse_7_5_6.m` before the combined file was committed) |

---

## 2. .docx (the spec originator) — **the tie-breaker**

| item | value |
|---|---|
| Archive URL | `https://www.3gpp.org/ftp/Specs/archive/38_series/38.901/38901-i00.zip` |
| Member | `38901-i00.docx` (2 356 159 bytes) — the Word source of TR 38.901 v18.0.0 |
| Archive SHA-256 | **`834a47fdb3d41699d3b27c822a6ab468ce242a320bce1adc7717971875355498`** |
| Archive size | 1 903 954 bytes |
| Local copy | `../refs/38901-i00.zip` (the archive itself, not the unpacked working copy) |
| `word/document.xml` | 4 185 402 bytes, **60 `<w:tbl>` tables** |
| Table indices used | **Table 7.5-6 Part-1 = docx table 21, Part-2 = table 22, Part-3 = table 23** |
| Working copy | unpacked into the **system temp directory** (`scm_parse_docx.m`); **the working copy `scm/docx_tmp/` was deleted** — it must never live inside the deliverable |

### Why the .docx is used

In the PDF text layer a **horizontally merged cell is justified across the
merged width**, so its text appears as several space-separated fragments
(`See    Table  7.4.1-1`) and the cell boundaries cannot be recovered from
the text. The .docx carries the structure explicitly (`<w:tc>` with
`<w:gridSpan>`), so every cell and every merged span is exact. The PDF
extraction therefore flags those rows as anomalies instead of guessing.

### What the .docx does NOT contain

* **Table 7.4.1-1 is an image in the .docx** (the document holds 94
  drawings), so the UMi-street-canyon NLOS shadow-fading standard deviation
  **7.82 dB** is read from the PDF text extract of the same document
  (`tr38901_v18_p29_30_table.txt`, line 47: `SF = 7.82  hBS =10m`).
* The Symbol-font characters (the ell of `lgDS`, the degree sign, the
  parameter names `cDS`/`cASD`/`cASA`/`cZSA`) are **lost in the .docx text
  as well**, so those labels are matched on the surviving ASCII part.
* The four cross-correlation rows whose second label half is a Symbol-font
  character are truncated in **both** the PDF text layer and the .docx
  (`ASD vs ?`, `ASA vs ?`, `DS vs ?`, `SF vs ?`): **NOT RECOVERABLE** from
  either source. They are not used by the generator.

---

## 3. What the two parsers produce

| file | source | content |
|---|---|---|
| `scm_table_7_5_6.csv` | PDF (`-table` extracts) | all of Table 7.5-6, 37 parameter rows x 14 scenario columns; the 4 merged/irregular rows are reported as anomalies in `../scm_parse_log.txt` |
| `scm_table_7_5_6_from_docx.csv` | .docx | the same table from the exact .docx structure (merged cells resolved) |
| `scm_umi_nlos_from_docx.csv` | .docx (+ the PDF extract for Table 7.4.1-1) | the 34 values the generator uses, **UMi-street-canyon NLOS column only**, each with its source table and docx table index |
| `../scm_check_table_values.m` | — | re-reads the committed text extracts and checks every value the generator uses (21/21) |

---

## 4. Version note

ETSI TR 138 901 **V19.5.0** (SHA-256
`6d29a37c1f254f4b9f8fd73a0be66bdb4480c6b32d0a64ef27505ca4188b1e4c`) was
fetched as a second version reference. **Table 7.5-6 Part-1 is NOT identical
between v18.0.0 and v19.5.0** (e.g. the UMi LOS `lgDS` mean is
`-0.24 log10(1+fc) - 7.14` in v18.0.0 and `-0.18 log10(1+fc) - 7.28` in
v19.5.0). This deliverable uses **v18.0.0**, the version the project pinned
in the 20261027 round.
