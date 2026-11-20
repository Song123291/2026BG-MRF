# Provenance - ETSI TR 138 901 V18.0.0 (2024-05)

Every table in this directory was extracted **from the specification PDF text layer**
by `extract_spec_tables.py`, not copied from any earlier round.  The PDF is a
read-only borrowed copy; the SHA-256 below is the project's pinned one.

| item | value |
|---|---|
| Document | ETSI TR 138 901 V18.0.0 (2024-05) = 3GPP TR 38.901 Rel-18 |
| PDF (read-only) | `<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf` |
| PDF SHA-256 | `983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa` |
| Extraction | `/mingw64/bin/pdftotext -table <pdf> full.txt` (Xpdf 4.06) |
| PDF page | printed page + 1 |

## Extracted tables

| CSV | source | PDF page (printed) | SHA-256 |
|---|---|---|---|
| `ray_cdlc_table.csv` | Table 7.7.1-3 (CDL-C clusters) | 72 | `85e2c7d75098924f4945f7a06ff95f53c6cc975dc3f0a7520bb3ab60feb8e053` |
| `ray_tdlc_table.csv` | Table 7.7.2-3 (TDL-C taps) | 74 | `78328fa6d62c3ea688d52fce0b50cd4dd9cdbf7fc9acf18dd32d5e0f56d01a7f` |
| `ray_offset_table.csv` | Table 7.5-3 (ray offset angles) | 38 | `561a566f706496b3c2231a2ccf2e0eea75409eb1f77110b5b064e04710755cea` |

The raw text windows the parser read are kept next to the CSVs:
`pdf_extract_cdlc.txt`, `pdf_extract_tdlc.txt`, `pdf_extract_753.txt`.

## Cross-checks performed at extraction time

1. CDL-C extraction vs the 20261027 round's `trl_cdl_c_table.csv` (read-only):
   11 fields x 24 rows identical.
2. TDL-C extraction vs the 24 taps hard-coded in the 20261026 round's
   `build_dd_channel.m`: identical.
3. **The 24 CDL-C clusters and the 24 TDL-C taps correspond item by item in
   normalised delay AND power** - this is the check the task asked for.
4. Table 7.5-3 extraction vs the 20261027 round's `trl_ray_offset_table.csv`
   base magnitudes: 10 values identical.

## Two things the specification does NOT fix (implementation conventions)

1. Table 7.5-3 prints only a `+/-` sign for each ray-number pair; it does
   **not** say which ray of the pair takes the plus sign.  This round assigns
   the signs by a random permutation (see the generator), not by a fixed
   odd-plus rule.
2. Clause 7.7.1 Step 2 says to couple the ray angles *randomly* but does not
   name a permutation; the permutation is drawn and recorded, never chosen.
