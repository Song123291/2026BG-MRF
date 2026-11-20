# Provenance - ETSI TR 138 901 V18.0.0 (2024-05) = 3GPP TR 38.901 Rel-18

Every table used in this round was extracted from the specification PDF text
layer.  The PDF is a read-only borrowed copy; the SHA-256 below is the project's
pinned one.

| item | value |
|---|---|
| Document | ETSI TR 138 901 V18.0.0 (2024-05) |
| PDF (read-only) | `<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf` |
| PDF SHA-256 | `983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa` |
| Extraction | `/mingw64/bin/pdftotext -table <pdf> full.txt` (Xpdf 4.06) |
| PDF page | printed page + 1 |

## Tables

| CSV | source | raw text window |
|---|---|---|
| `ray_cdlc_table.csv` | Table 7.7.1-3, the 24 CDL-C clusters: normalised delay, power, AOD, AOA, ZOD, ZOA and the per-cluster cASD / cASA / cZSD / cZSA / XPR | `pdf_extract_7_7_1.txt` |
| `ray_tdlc_table.csv` | Table 7.7.2-3, the 24 TDL-C taps | `pdf_extract_7_7_1.txt` |
| `ray_offset_table.csv` | Table 7.5-3, the ray offset angles within a cluster | `pdf_extract_7_5_3.txt` |
| `table_7_7_3_2_uma.csv` | **Table 7.7.3-2, the UMa row** (scenario specific scaling factors, *for information only*) | `pdf_extract_7_7_3_2.txt` |

The 28 GHz UMa entries of Table 7.7.3-2 are **266 ns** (normal-delay profile)
and **841 ns** (long-delay profile); those are the two DS values the task
prescribes for the 28 GHz ground group.  The 2 GHz UMa entries are
363 ns / 1148 ns - the 2 GHz compatibility group of this round uses its own
300 ns / 1000 ns and therefore does NOT cite this table.

## The continuous PAS clauses that this round relies on

Raw text window: `pdf_extract_7_5_pas.txt` (clause 7.5, Step 7).

| what | clause | what the specification says |
|---|---|---|
| azimuth PAS | clause 7.5, equations (7.5-11) and (7.5-13) | the AOA of a cluster is a random sign X_n in {+1,-1} times the cluster angle plus a Gaussian component Y_n ~ N(0,(ASA/7)^2); the note in clause 7.5 states that *"the composite PAS in azimuth of all clusters is modelled as wrapped Gaussian"* |
| zenith PAS | clause 7.5, equations (7.5-14), (7.5-16), (7.5-18) | the ZOA is the inverse Laplacian (7.5-14) with the scale C of Table 7.5-4, plus a random sign and a Gaussian component Y_n ~ N(0,(ZSA/7)^2); the note in clause 7.5 states that *"the ZOD/ZOA distributions are modelled by a Laplacian"* |
| the seven sigma convention | clause 7.5, equations (7.5-11) and (7.5-16) | the angular spread enters as (ASA/7) and (ZSA/7): **seven standard deviations span the angular spread** |
| zenith wrapping | clause 7.5, after equation (7.5-18) | *"Assuming that theta_{n,m,ZOA} is wrapped within [0,360], if theta_{n,m,ZOA} is in [180,360], then theta_{n,m,ZOA} is set to (360 - theta_{n,m,ZOA})"* |
| azimuth wrapping | clause 7.7.5.1 note | *"The azimuth angles of alpha_AOD, alpha_AOA should be wrapped around to be within [-180,180] degrees"* |
| CDL ray angles | clause 7.7.1 Step 1, equation (7.7-0a) | alpha_{n,m,AOA} = alpha_{n,AOA} + cASA * alpha_m, with alpha_m the ray offsets of Table 7.5-3 |
| CDL random coupling | clause 7.7.1 Step 2 | the ray angles are coupled randomly inside the cluster |

## What this round adds on top of the specification

The specification defines the angle of a ray (7.7-0a) and the cluster angle
statistics; it does **not** define a continuous intra-cluster angular power
spectrum for the CDL models.  This round therefore keeps TWO things apart:

1. **The reference group - the standard 20-ray programme.**  The rays are
   generated exactly as in clause 7.7.1 and each one is placed on one integer
   Doppler bin, which is the standard integer DD approximation.
2. **The continuous model - "TDL-C power delay profile with a
   literature-supported continuous PAS, integer DD extension".**  Its azimuth
   density is a wrapped Gaussian and its zenith density is a Laplacian - the
   two PAS shapes clause 7.5 itself uses - and its Doppler spectrum is the
   integral of that density over the integer Doppler intervals.

The continuous model is scaled so that its angular **rms** spread reproduces the
rms spread of the SAME cluster's 20 standard rays.  The minimum and maximum
ray angles are **not** used as a physical boundary, and no tail is truncated to
reach a wanted profile.  The azimuth and the zenith are assumed **independent**,
which is how clause 7.5 generates them (separate draws in (7.5-11) and (7.5-16)).

The continuous model is a RESEARCH EXTENSION.  It is never described as the
standard 20-ray model itself.
