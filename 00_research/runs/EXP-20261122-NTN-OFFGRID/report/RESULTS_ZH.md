# EXP-20261122-NTN-OFFGRID -- 实验报告（off-grid / 分数时延失配对照轮）

> 本报告的**每一个数字**都由 `tools/og_report.py` 从交付表读出；报告里没有任何手写数字。
> 轮次目录：`00_research/runs/EXP-20261122-NTN-OFFGRID/`

---

## 0. 一句话

**本轮把「真值被量化到整数格」这一步的代价单独隔离出来**：保留连续的 (delay, Doppler) 真值，用**连续口径**的表示生成观测、用**连续口径**的评分器评分，并把「整数格目标下的评分」作为对照同时给出。

**回答审稿人的那一问（真实径是分数的，量化到格上的损失会不会改变排序）**：

- **排序是否改变**：`GRID/SC_I`（代理口径）与 `OFFGRID/SC_C`（连续口径）的七臂名次在 **3 / 7** 个 SNR 点上完全相同，4 个点上不同。
- **代理口径下的区间是否跨零**：（代理口径 `GRID/SC_I` 与连续口径 `OFFGRID/SC_C` 两者的 95 % 配对 bootstrap 区间）。
- **`BG+MRF` 相对 `BG` 的配对增益**（连续口径，连续世界）：

| SNR (dB) | 代理口径 (GRID/SC_I) | 连续口径 (OFFGRID/SC_C) | 符号是否相同 |
|---|---|---|---|
| 0 | 7.0491 [6.4953, 7.6390] | 5.9434 [5.5142, 6.3799] | 是 |
| 5 | 5.5446 [4.9222, 6.2153] | 4.3703 [3.9992, 4.7613] | 是 |
| 10 | 2.0407 [1.5141, 2.5858] | 1.1851 [0.8506, 1.5271] | 是 |
| 15 | 0.5617 [0.2776, 0.8569] | 0.4775 [0.2785, 0.6976] | 是 |
| 20 | 0.2488 [0.0956, 0.4436] | 0.0935 [-0.1320, 0.2870] | 是 |
| 25 | 0.0829 [0.0135, 0.1963] | 0.1230 [0.0150, 0.2556] | 是 |
| 30 | 0.0174 [-0.0455, 0.0905] | 0.0417 [-0.0236, 0.1168] | 是 |

  - **20 dB**：代理口径 [+0.0956, +0.4436] dB（不跨零），连续口径 [-0.1320, +0.2870] dB（跨零）。

---

## 1. 口径与关键门（M1：两个评分器在真值恰在格上时**逐位一致**）

| 门 | 判定 | 读数 |
|---|---|---|
| `M1` | **PASS** | 45 estimates compared, 0 differ (the max relative difference is 0); the on-grid truth is bitwise the rounded map in 3 of 3 cases; the re-fit h_hat hashes match the delivered ones in 21 of 21 |
| `M2` | **PASS** | the per-ray energy is preserved in 40 of 40 cases; the split lies inside the candidate set in 40 of 40 cases; the total energy of the map differs by a median of 27.66 % and at most 103.95 % (the coherent addition of the coincident rays in the rounded map -- a measured quantity, not a gate) |
| `M3` | **PASS** | 3920 unique keys out of 3920 expected; 0 missing or duplicated |
| `M4` | **PASS** | 0 slots with more than one input hash |
| `M5` | **PASS** | 4480 input hashes compared, 0 mismatches |
| `M6` | **PASS** | 4480 NMSE values compared, 0 differ by more than 1e-12; 4480 h_hat hashes compared, 0 differ |
| `M7` | **PASS** | 0 failed slots; 0 rows with a non-finite NMSE; 0 rows above the budget; 0 failures without a reason |
| `M8` | **PASS** |  MAIN01: the recomputed floor is 0.449852 dB; MAIN02: the recomputed floor is -1.366707 dB; MAIN03: the recomputed floor is -1.517051 dB;3 of 3 recomputations agree to 1e-12 |
| `M9` | **PASS** | 1125 files listed, 0 differ or are missing () |
| `M10` | **PASS** | 6 of 6 tables exist; 4 of 4 figures have their source table |
| `M11` | **PASS** | 6 of 6 declarations present (missing: ); 2 of 2 engine files are bit-identical to the upstream |
| `M12` | **PASS** | maxNumCompThreads = 6; the GRID world reproduces the upstream hash in 4480 of 4480 rows (a drift would move it) |

【档案门】本轮轮次完成后的四道档案门（`validate_structure` / `verify_ledger` / `check_state_transitions` / `audit_parameters`）的逐条输出见 `evidence/archive_gates.txt`（全绿 PASS）。

**M1 是本轮的关键门**：它证明新的连续口径评分器是冻结评分器 `nt6_score` 的**忠实推广**（真值恰在格上时两者**浮点完全相等**，不是「接近」），而不是换了一套约定。

---

## 2. 两个世界 × 两个口径：全网格 NMSE

`GRID` 世界 = 整数格真值生成观测（**逐位就是上游程序**，门 `M5`/`M6`）；`OFFGRID` 世界 = 连续真值生成观测。口径 `SC_I` = 冻结评分器对整数格目标；`SC_C` = 连续口径评分器对连续目标。

| SNR (dB) | 臂 | GRID/SC_I (dB) | GRID/SC_C (dB) | OFFGRID/SC_I (dB) | OFFGRID/SC_C (dB) |
|---|---|---|---|---|---|
| 0 | E-SBL | -9.352 | 0.533 | 0.744 | -8.745 |
| 0 | PC-SBL | -3.925 | 1.355 | 1.581 | -3.919 |
| 0 | PC-SBL(paper) | -12.247 | 0.170 | 0.341 | -10.738 |
| 0 | PC-SBL(paper_rel) | -11.851 | 0.183 | 0.342 | -10.315 |
| 0 | PC-SBL(no-coupling) | -2.900 | 1.723 | 1.982 | -2.869 |
| 0 | BG | -6.323 | 0.247 | 0.398 | -6.101 |
| 0 | BG+MRF | -12.965 | 0.350 | 0.546 | -11.702 |
| 5 | E-SBL | -14.416 | 0.408 | 0.619 | -13.518 |
| 5 | PC-SBL | -7.283 | 0.805 | 1.014 | -7.213 |
| 5 | PC-SBL(paper) | -17.271 | 0.307 | 0.494 | -15.712 |
| 5 | PC-SBL(paper_rel) | -17.218 | 0.301 | 0.489 | -15.282 |
| 5 | PC-SBL(no-coupling) | -6.729 | 0.887 | 1.101 | -6.599 |
| 5 | BG | -12.994 | 0.331 | 0.536 | -12.153 |
| 5 | BG+MRF | -18.288 | 0.371 | 0.587 | -16.438 |
| 10 | E-SBL | -19.525 | 0.383 | 0.592 | -18.354 |
| 10 | PC-SBL | -11.181 | 0.462 | 0.653 | -10.973 |
| 10 | PC-SBL(paper) | -20.253 | 0.368 | 0.568 | -19.059 |
| 10 | PC-SBL(paper_rel) | -23.003 | 0.356 | 0.558 | -19.987 |
| 10 | PC-SBL(no-coupling) | -10.692 | 0.464 | 0.650 | -10.359 |
| 10 | BG | -21.835 | 0.373 | 0.583 | -19.466 |
| 10 | BG+MRF | -23.697 | 0.379 | 0.589 | -20.696 |
| 15 | E-SBL | -24.615 | 0.375 | 0.584 | -23.289 |
| 15 | PC-SBL | -14.806 | 0.312 | 0.496 | -14.348 |
| 15 | PC-SBL(paper) | -21.672 | 0.384 | 0.588 | -21.192 |
| 15 | PC-SBL(paper_rel) | -28.906 | 0.368 | 0.574 | -25.027 |
| 15 | PC-SBL(no-coupling) | -13.983 | 0.298 | 0.473 | -13.308 |
| 15 | BG | -28.383 | 0.373 | 0.583 | -25.146 |
| 15 | BG+MRF | -28.909 | 0.376 | 0.584 | -25.570 |
| 20 | E-SBL | -29.690 | 0.375 | 0.581 | -28.424 |
| 20 | PC-SBL | -17.349 | 0.256 | 0.439 | -16.584 |
| 20 | PC-SBL(paper) | -24.024 | 0.382 | 0.587 | -23.799 |
| 20 | PC-SBL(paper_rel) | -34.469 | 0.373 | 0.577 | -30.850 |
| 20 | PC-SBL(no-coupling) | -16.010 | 0.241 | 0.412 | -14.986 |
| 20 | BG | -34.083 | 0.375 | 0.580 | -30.809 |
| 20 | BG+MRF | -34.461 | 0.376 | 0.580 | -30.923 |
| 25 | E-SBL | -34.730 | 0.374 | 0.580 | -33.492 |
| 25 | PC-SBL | -18.635 | 0.237 | 0.419 | -17.651 |
| 25 | PC-SBL(paper) | -27.541 | 0.376 | 0.581 | -27.318 |
| 25 | PC-SBL(paper_rel) | -39.510 | 0.375 | 0.578 | -36.392 |
| 25 | PC-SBL(no-coupling) | -16.927 | 0.222 | 0.392 | -15.698 |
| 25 | BG | -39.541 | 0.375 | 0.579 | -36.014 |
| 25 | BG+MRF | -39.651 | 0.375 | 0.579 | -36.165 |
| 30 | E-SBL | -39.757 | 0.374 | 0.579 | -38.474 |
| 30 | PC-SBL | -19.136 | 0.231 | 0.413 | -18.055 |
| 30 | PC-SBL(paper) | -31.791 | 0.371 | 0.575 | -31.381 |
| 30 | PC-SBL(paper_rel) | -44.360 | 0.375 | 0.579 | -41.291 |
| 30 | PC-SBL(no-coupling) | -17.263 | 0.217 | 0.385 | -15.951 |
| 30 | BG | -44.716 | 0.375 | 0.579 | -41.122 |
| 30 | BG+MRF | -44.752 | 0.374 | 0.577 | -41.163 |

---

## 3. 排序是否改变（G1 / H2）

- **0 dB**：代理口径（GRID/SC_I）`BG+MRF > PC-SBL(paper) > PC-SBL(paper_rel) > E-SBL > BG > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`BG+MRF > PC-SBL(paper) > PC-SBL(paper_rel) > E-SBL > BG > PC-SBL > PC-SBL(no-coupling)` ⇒ **相同**（0 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.0000 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(paper) > PC-SBL(paper_rel) > BG > BG+MRF > E-SBL > PC-SBL > PC-SBL(no-coupling)`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(paper) > PC-SBL(paper_rel) > BG > BG+MRF > E-SBL > PC-SBL > PC-SBL(no-coupling)`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。
- **5 dB**：代理口径（GRID/SC_I）`BG+MRF > PC-SBL(paper) > PC-SBL(paper_rel) > E-SBL > BG > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`BG+MRF > PC-SBL(paper) > PC-SBL(paper_rel) > E-SBL > BG > PC-SBL > PC-SBL(no-coupling)` ⇒ **相同**（0 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.0000 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(paper_rel) > PC-SBL(paper) > BG > BG+MRF > E-SBL > PC-SBL > PC-SBL(no-coupling)`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(paper_rel) > PC-SBL(paper) > BG > BG+MRF > E-SBL > PC-SBL > PC-SBL(no-coupling)`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。
- **10 dB**：代理口径（GRID/SC_I）`BG+MRF > PC-SBL(paper_rel) > BG > PC-SBL(paper) > E-SBL > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`BG+MRF > PC-SBL(paper_rel) > BG > PC-SBL(paper) > E-SBL > PC-SBL > PC-SBL(no-coupling)` ⇒ **相同**（0 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.0000 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(paper_rel) > PC-SBL(paper) > BG > BG+MRF > E-SBL > PC-SBL > PC-SBL(no-coupling)`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(paper_rel) > PC-SBL(paper) > BG > BG+MRF > E-SBL > PC-SBL(no-coupling) > PC-SBL`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。
- **15 dB**：代理口径（GRID/SC_I）`BG+MRF > PC-SBL(paper_rel) > BG > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`BG+MRF > BG > PC-SBL(paper_rel) > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)` ⇒ ****不同****（1 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.5225 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper_rel) > BG > E-SBL > BG+MRF > PC-SBL(paper)`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper_rel) > BG > E-SBL > BG+MRF > PC-SBL(paper)`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。
- **20 dB**：代理口径（GRID/SC_I）`PC-SBL(paper_rel) > BG+MRF > BG > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`BG+MRF > PC-SBL(paper_rel) > BG > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)` ⇒ ****不同****（1 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.0086 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper_rel) > E-SBL > BG > BG+MRF > PC-SBL(paper)`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper_rel) > BG > BG+MRF > E-SBL > PC-SBL(paper)`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。
- **25 dB**：代理口径（GRID/SC_I）`BG+MRF > BG > PC-SBL(paper_rel) > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`PC-SBL(paper_rel) > BG+MRF > BG > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)` ⇒ ****不同****（2 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.1406 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(no-coupling) > PC-SBL > E-SBL > PC-SBL(paper_rel) > BG+MRF > BG > PC-SBL(paper)`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper_rel) > BG+MRF > BG > E-SBL > PC-SBL(paper)`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。
- **30 dB**：代理口径（GRID/SC_I）`BG+MRF > BG > PC-SBL(paper_rel) > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)`；连续口径（OFFGRID/SC_C）`PC-SBL(paper_rel) > BG+MRF > BG > E-SBL > PC-SBL(paper) > PC-SBL > PC-SBL(no-coupling)` ⇒ ****不同****（2 对臂换位，被换位的一对中**最大的 NMSE 间距**为 0.3920 dB）。
  - 只换评分口径（同一份观测，GRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper) > BG+MRF > E-SBL > PC-SBL(paper_rel) > BG`
  - 只换评分口径（同一份观测，OFFGRID 世界）：`PC-SBL(no-coupling) > PC-SBL > PC-SBL(paper) > BG+MRF > PC-SBL(paper_rel) > BG > E-SBL`
    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。

**G1 的判定：FAIL** —— 3 of 7 SNR points keep the order, 4 change it (the detail gives the number of flipped pairs and the LARGEST NMSE MARGIN OF A FLIPPED PAIR, i.e. HOW BIG THE NEAR-TIED ARMS ARE);  0 dB: the order is kept; 5 dB: the order is kept; 10 dB: the order is kept; 15 dB: 1 pairs flip, the largest margin of a flipped pair is 0.5225 dB; 20 dB: 1 pairs flip, the largest margin of a flipped pair is 0.0086 dB; 25 dB: 2 pairs flip, the largest margin of a flipped pair is 0.1406 dB; 30 dB: 2 pairs flip, the largest margin of a flipped pair is 0.3920 dB;

---

## 4. 臂间配对增益（两口径 × 两世界）

正 = 新臂更好。区间 = 逐点 95 % 配对 bootstrap（9999 次，种子 391028001，独立单元 = 信道）。

**本表的约定（与全档案一致）**：增益 = NMSE_dB(参照臂) − NMSE_dB(处理臂)，**正 = 处理臂更好**；列「新臂」= 处理臂、列「参照臂」= 参照臂。**耦合那一行的处理臂取耦合臂**（`PC-SBL`），因此该行的增益 = NMSE_dB(`no-coupling`) − NMSE_dB(`coupled`)，**正 = 耦合是净正贡献** ⇒ 与 `CLM-NTN-009`（第一族）与 `CLM-NTN-011`（第二族）**同一约定**；⇒ **两族都是耦合更好，但数值不可直接并排**（符号表达式相反，且量级族相关）。

| 新臂 | 参考臂 | SNR | GRID/SC_I | GRID/SC_C | OFFGRID/SC_I | OFFGRID/SC_C |
|---|---|---|---|---|---|---|
| BG+MRF | BG | 0 | 7.0491 [6.4953, 7.6390] | 0.0365 [-0.0821, 0.1600] | -0.0299 [-0.1480, 0.0954] | 5.9434 [5.5142, 6.3799] |
| BG+MRF | BG | 5 | 5.5446 [4.9222, 6.2153] | -0.0091 [-0.0425, 0.0252] | -0.0262 [-0.0529, 0.0024] | 4.3703 [3.9992, 4.7613] |
| BG+MRF | BG | 10 | 2.0407 [1.5141, 2.5858] | -0.0040 [-0.0167, 0.0046] | -0.0035 [-0.0098, 0.0029] | 1.1851 [0.8506, 1.5271] |
| BG+MRF | BG | 15 | 0.5617 [0.2776, 0.8569] | -0.0031 [-0.0077, -0.0003] | -0.0007 [-0.0026, 0.0010] | 0.4775 [0.2785, 0.6976] |
| BG+MRF | BG | 20 | 0.2488 [0.0956, 0.4436] | -0.0010 [-0.0029, 0.0002] | 0.0002 [-0.0009, 0.0014] | 0.0935 [-0.1320, 0.2870] |
| BG+MRF | BG | 25 | 0.0829 [0.0135, 0.1963] | 0.0003 [-0.0002, 0.0006] | 0.0007 [0.0005, 0.0010] | 0.1230 [0.0150, 0.2556] |
| BG+MRF | BG | 30 | 0.0174 [-0.0455, 0.0905] | 0.0008 [0.0006, 0.0010] | 0.0013 [0.0010, 0.0016] | 0.0417 [-0.0236, 0.1168] |
| PC-SBL(paper_rel) | PC-SBL | 0 | 8.4400 [7.7546, 9.2454] | 1.2881 [1.1326, 1.4501] | 1.3519 [1.1904, 1.5361] | 6.8288 [6.2906, 7.3754] |
| PC-SBL(paper_rel) | PC-SBL | 5 | 10.5095 [9.7850, 11.3512] | 0.5791 [0.4977, 0.6657] | 0.5903 [0.5090, 0.6806] | 8.4096 [7.9516, 8.8837] |
| PC-SBL(paper_rel) | PC-SBL | 10 | 12.5068 [11.6826, 13.4224] | 0.1430 [0.1066, 0.1836] | 0.1256 [0.0908, 0.1622] | 9.3097 [8.8612, 9.7666] |
| PC-SBL(paper_rel) | PC-SBL | 15 | 14.7025 [13.8530, 15.5866] | -0.0346 [-0.0587, -0.0065] | -0.0652 [-0.0842, -0.0453] | 10.8835 [10.2729, 11.5009] |
| PC-SBL(paper_rel) | PC-SBL | 20 | 17.3584 [16.5494, 18.2455] | -0.1028 [-0.1284, -0.0747] | -0.1344 [-0.1546, -0.1132] | 14.0864 [13.3590, 14.7918] |
| PC-SBL(paper_rel) | PC-SBL | 25 | 20.8898 [19.9638, 21.8821] | -0.1258 [-0.1530, -0.0967] | -0.1575 [-0.1795, -0.1345] | 18.3221 [17.5376, 19.0863] |
| PC-SBL(paper_rel) | PC-SBL | 30 | 24.9971 [24.0181, 26.0047] | -0.1329 [-0.1610, -0.1030] | -0.1652 [-0.1881, -0.1416] | 22.6807 [21.7934, 23.5576] |
| PC-SBL(paper) | PC-SBL | 0 | 8.7518 [8.1260, 9.4431] | 1.2957 [1.1513, 1.4464] | 1.3528 [1.1924, 1.5357] | 7.2219 [6.6809, 7.7724] |
| PC-SBL(paper) | PC-SBL | 5 | 10.2467 [9.8093, 10.7034] | 0.5707 [0.4937, 0.6514] | 0.5849 [0.5043, 0.6742] | 8.7601 [8.3680, 9.1741] |
| PC-SBL(paper) | PC-SBL | 10 | 9.2449 [8.9522, 9.5433] | 0.1317 [0.0974, 0.1683] | 0.1137 [0.0811, 0.1480] | 8.2633 [7.9869, 8.5581] |
| PC-SBL(paper) | PC-SBL | 15 | 6.9176 [6.7466, 7.0819] | -0.0521 [-0.0757, -0.0247] | -0.0820 [-0.1001, -0.0634] | 6.8461 [6.6844, 7.0056] |
| PC-SBL(paper) | PC-SBL | 20 | 6.4729 [6.1762, 6.7734] | -0.1131 [-0.1388, -0.0851] | -0.1452 [-0.1651, -0.1242] | 6.8992 [6.5279, 7.2768] |
| PC-SBL(paper) | PC-SBL | 25 | 8.4478 [7.8771, 9.0030] | -0.1285 [-0.1559, -0.0993] | -0.1605 [-0.1825, -0.1376] | 9.0583 [8.4192, 9.6902] |
| PC-SBL(paper) | PC-SBL | 30 | 12.0337 [11.2963, 12.7378] | -0.1308 [-0.1587, -0.1015] | -0.1624 [-0.1852, -0.1389] | 12.5628 [11.8022, 13.3076] |
| PC-SBL | PC-SBL(no-coupling) | 0 | 1.0579 [0.9824, 1.1334] | 0.3770 [0.3359, 0.4176] | 0.4166 [0.3674, 0.4668] | 1.0920 [1.0062, 1.1796] |
| PC-SBL | PC-SBL(no-coupling) | 5 | 0.5605 [0.5244, 0.5952] | 0.0877 [0.0704, 0.1049] | 0.0941 [0.0741, 0.1152] | 0.6239 [0.5835, 0.6638] |
| PC-SBL | PC-SBL(no-coupling) | 10 | 0.4759 [0.4271, 0.5238] | 0.0058 [-0.0083, 0.0207] | -0.0018 [-0.0179, 0.0151] | 0.6001 [0.5465, 0.6541] |
| PC-SBL | PC-SBL(no-coupling) | 15 | 0.7634 [0.6575, 0.8646] | -0.0091 [-0.0255, 0.0080] | -0.0232 [-0.0401, -0.0060] | 0.9860 [0.8814, 1.0870] |
| PC-SBL | PC-SBL(no-coupling) | 20 | 1.2256 [1.0692, 1.3710] | -0.0094 [-0.0276, 0.0091] | -0.0270 [-0.0448, -0.0095] | 1.5399 [1.3979, 1.6727] |
| PC-SBL | PC-SBL(no-coupling) | 25 | 1.5912 [1.4062, 1.7585] | -0.0086 [-0.0277, 0.0109] | -0.0276 [-0.0459, -0.0095] | 1.9554 [1.7890, 2.1095] |
| PC-SBL | PC-SBL(no-coupling) | 30 | 1.7786 [1.5811, 1.9575] | -0.0082 [-0.0276, 0.0115] | -0.0277 [-0.0463, -0.0095] | 2.1590 [1.9772, 2.3322] |
| E-SBL | BG | 0 | 3.0937 [2.9046, 3.2975] | -0.1743 [-0.2729, -0.0763] | -0.2512 [-0.3564, -0.1413] | 2.7126 [2.5422, 2.8864] |
| E-SBL | BG | 5 | 1.2691 [1.0156, 1.5096] | -0.0549 [-0.0790, -0.0313] | -0.0609 [-0.0886, -0.0317] | 1.2936 [1.1032, 1.4710] |
| E-SBL | BG | 10 | -2.7029 [-3.1313, -2.3086] | -0.0077 [-0.0158, 0.0007] | -0.0070 [-0.0152, 0.0010] | -1.2529 [-1.4489, -1.0634] |
| E-SBL | BG | 15 | -4.2737 [-4.8443, -3.7402] | -0.0026 [-0.0064, 0.0011] | -0.0008 [-0.0038, 0.0020] | -1.9784 [-2.2093, -1.7593] |
| E-SBL | BG | 20 | -4.9604 [-5.5441, -4.3990] | 0.0004 [-0.0016, 0.0023] | -0.0004 [-0.0020, 0.0011] | -2.5015 [-2.7906, -2.2319] |
| E-SBL | BG | 25 | -5.2290 [-5.7939, -4.7069] | 0.0010 [-0.0002, 0.0023] | -0.0005 [-0.0012, 0.0002] | -2.6790 [-2.9734, -2.3938] |
| E-SBL | BG | 30 | -5.3287 [-5.8822, -4.8230] | 0.0007 [-0.0001, 0.0016] | -0.0004 [-0.0008, -0.0001] | -2.8169 [-3.1147, -2.5328] |

---

## 5. 地板：整数格代理自身对连续真值的失配（G3 / H4、G4 / H5）

| 量 | 中位数（40 条信道） | 读数 |
|---|---|---|
| 劈裂口径的**地板**（= 整数格代理到连续真值的距离） | **-0.2520 dB** | 任何格估计在连续口径下能达到的最好值 |
| 匹配滤波（DD 域）口径的**地板** | **0.8837 dB** | 代理目标与物理连续信道在 DD 响应上的失配 |
| 劈裂口径的**候选格外能量占比** | 0.0000 % | 该口径下的不可恢复部分 |
| 匹配滤波口径的**候选格外能量占比** | 4.7688 % | 诊断口径下的不可恢复部分 |
| **量化偏移**（到最近格的距离）的中位数 | 时延 0.4910 / 多普勒 0.4956 格 | 真值确实是分数的（上限 0.5 格） |
| 整数格真值占用的格数 | 8.0 | 80 条射线落到这么多格 |
| 连续（劈裂）真值占用的格数 | 16.0 | 分数位置把它摊到了这么多格 |

**G3（H4：地板 vs 各臂上报的精度）判定：PASS** —— the median floor over the 40 channels is -0.2520 dB (the NMSE of the best grid estimate of the continuous truth); the floor is above the best proxy NMSE at 7 of 7 SNR points;  0 dB: the floor is -0.252 dB and the best proxy NMSE is -12.965 dB; 5 dB: the floor is -0.252 dB and the best proxy NMSE is -18.288 dB; 10 dB: the floor is -0.252 dB and the best proxy NMSE is -23.697 dB; 15 dB: the floor is -0.252 dB and the best proxy NMSE is -28.909 dB; 20 dB: the floor is -0.252 dB and the best proxy NMSE is -34.469 dB; 25 dB: the floor is -0.252 dB and the best proxy NMSE is -39.651 dB; 30 dB: the floor is -0.252 dB and the best proxy NMSE is -44.752 dB;

**G4（H5：连续口径对臂间差异的压缩）判定：PASS** —— the spread shrinks at 7 of 7 SNR points;  0 dB: the inter-arm spread is 10.065 dB (proxy) vs 8.833 dB (off-grid); 5 dB: the inter-arm spread is 11.559 dB (proxy) vs 9.839 dB (off-grid); 10 dB: the inter-arm spread is 13.006 dB (proxy) vs 10.338 dB (off-grid); 15 dB: the inter-arm spread is 14.926 dB (proxy) vs 12.263 dB (off-grid); 20 dB: the inter-arm spread is 18.459 dB (proxy) vs 15.937 dB (off-grid); 25 dB: the inter-arm spread is 22.724 dB (proxy) vs 20.695 dB (off-grid); 30 dB: the inter-arm spread is 27.489 dB (proxy) vs 25.340 dB (off-grid);

---

## 6. 结论与**必须随结论一起声明**的边界

1. **目标对象是「整数格路径栅格」这一代理**（`OI-008`）。本轮**不推翻**它：本轮**测的就是**这个代理在 off-grid 下的代价。
2. **观测按理想公共多普勒补偿**（`IDEAL_CFO`，`TIV-006`）。
3. **绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）。
4. **off-grid 评分口径的绝对电平与第一族（整数格口径）的绝对电平不可直接并排读**（`TIV-007`）：两者的目标口径不同（代理 vs 连续），绝对 NMSE 只在**同一口径内**可比。
5. **信道是「a standards-based conditional NTN channel realization」**，**不得**写成实测信道 / 真实铁路信道 / 实际卫星链路。
6. **本轮故意复用同一批 40 条 NTN 信道**（与 `EXP-20261112-NTN-SCENARIO` 同一批连续真值）⇒ **本轮不是独立确认**；本轮换的是**评分/目标口径**，不是信道。
7. **先验在 TDL-C 族标定，本轮不调参**：失配如实报告。
8. **连续口径是本工程的一个明确约定**（劈裂 = 观测口径；匹配滤波 = 诊断口径），**不是**唯一的「连续真值表示」；换一种约定，地板的数值会变。
9. **本轮测的是「目标口径」的影响**，**不是**「分数时延对接收机的影响」（没有 ICI、没有同步器、没有分数时延估计器）。
10. **不得**把任何 PC 臂的表现读成「PC 先验不适合 NTN」（`CLM-NTN-008`）。

---

## 7. 交付物

| 文件 | 内容 |
|---|---|
| `results/per_slot_all.csv` | 3920 行逐槽位结果（2 世界 × 40 信道 × 7 SNR × 7 臂） |
| `results/summary_by_snr.csv` | 两世界 × 两口径的逐臂汇总（线性 NMSE、dB、逐点区间、占用格 NMSE） |
| `results/gains_by_snr.csv` | 两世界 × 两口径的**全配对**增益表 |
| `results/ranking_by_snr.csv` | 两世界 × 两口径的七臂名次 |
| `results/floor_by_case.csv` | 逐例的地板与覆盖 |
| `results/floor_dirichlet.csv` | 逐例的匹配滤波（DD 域）诊断 |
| `results/checks_table.csv` | 门表 |
| `checks.txt` | 判决文件 |
| `figures/` | 四张图（png + pdf + fig） |
| `data/` | 每张图的源数据 |
| `evidence/figure_qa.csv` | 图件像素级 QA |
