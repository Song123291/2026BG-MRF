# 参数与核验记录

轮次标识：`TDLC_FRACTIONAL_HEATMAP_20261111_V1`
生成日期：2026-11-11
源轮次（只读）：`<WORKTREE>/项目迁移/experiments/BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106`
环境：MATLAB R2023b (23.2.0.2365128) + 5G Toolbox

> 源轮次与 `current_program_r2` 全程**只读**，本轮未向其中写入任何文件。
> 机器可读版本：`protocol/PARAMETERS.json`；核验的机器可读版本：`results/CHECKS.csv`、
> `results/DELIVERED_VERIFICATION.csv`。

---

## 1. 参数登记

### 1.1 波形与网格

| 参数 | 取值 | 来源 |
|---|---|---|
| N（块数） | 64 | 源轮次 `wv_config.m` |
| M（每块采样） | 128 | 同上 |
| 子载波间隔 Δf | 15 000 Hz | 同上 |
| 采样率 fs = M·Δf | 1 920 000 Hz | 推导 |
| 帧长 | 8192 有用采样 = 4.2666667 ms | 推导 |
| 时延格 Δτ = 1/(M·Δf) | 0.520833333 µs（= 1 采样 @1.92 MHz） | 推导 |
| 多普勒格 Δν = Δf/N | 234.375 Hz | 推导 |
| CP | 40 采样（占发射流 40/8232 = 0.486%） | 源轮次 |
| 导频 | DD（行 33，列 65）=（多普勒格 0，时延格 64），幅度 1 | 源轮次 |
| 调制/解调 | 幺正 ISFFT → 幺正 IFFT → 串行化（逆过程精确） | `hm_modulate.m` / `hm_demodulate.m` |

### 1.2 物理信道

| 参数 | 取值 | 来源 |
|---|---|---|
| 模型 | `nrTDLChannel`，`DelayProfile='TDL-C'` | TR 38.901 表 7.7.2 |
| 时延扩展 | 1000 ns（`DelaySpread=1e-6`） | 源轮次 |
| 路径数 | 24（工具箱实测） | 实测 |
| 路径时延 | 0 – 8652.3 ns（连续，不取整到时延格） | 工具箱 `info.PathDelays` |
| 路径滤波器 | 32 行 × 24 列；路径 1 为**单抽头**（行 8），其余 23 条为 **16 抽头分数时延核** | 工具箱 `getPathFilters()` |
| 体延迟 ChannelFilterDelay | **7 采样**（= 3.645833 µs） | 工具箱 `info`，核验 C05 |
| 最大多普勒 | 1875 Hz | 源轮次 |
| 载频 / 速度 | 5.9 GHz / 342.98289686440677 km/h | 源轮次 |
| Jakes 正弦条数 | 48 | 源轮次 |
| 路径增益归一化 | `NormalizePathGains=true`，`NormalizeChannelOutputs=false` | 源轮次 |
| 传播实现 | **直接采用工具箱输出**，不自建传播模型 | 源轮次契约 |

### 1.3 样本与种子

| 项 | 取值 |
|---|---|
| 信道编号 | **ci = 1**（源轮次首个开发信道 `ci_dev(1)`） |
| 衰落种子 | **4110300001**（源轮次规则 `4110300000 + ci`） |
| 种子是否搜索 | **否**，按登记规则直接取用 |
| 数据种子 / 噪声种子 | **本轮不使用**（纯导频、无噪声） |
| 估计器调用 | **0 次**（本轮不跑任何算法） |

### 1.4 坐标约定

| 量 | 定义 |
|---|---|
| 行 = 多普勒格 | k = 行号 − 33；ν = k·234.375 Hz（有符号） |
| 列 = 时延格 | l = 列号 − 1；Δτ = 0.520833 µs |
| 图的横轴 | τ_rel = (列号 − 65)·Δτ（相对导频的 DD 格位置） |
| 图的纵轴 | ν = (行号 − 33)·234.375 Hz |
| 周期 | 多普勒轴 64、时延轴 128（本轮能量未触边界，无折返） |

### 1.5 显示规则

| 项 | 取值 |
|---|---|
| 功率 | `abs(Y).^2` |
| 参考 P_ref | `max(abs(Y).^2)` = 0.09867183862（全网格峰值），**F1 与 F2 共用** |
| 显示值 | `10·log10(abs(Y).^2 / P_ref)` |
| 显示范围 | −60 … 0 dB，F1 与 F2 共用同一色标 |
| 低于下限的非零单元 | 着为下限色（F1/F2）；F3 的 (a)–(d) 改为透明（图题已写明理由） |
| 精确零单元 | 不着色（透明，透出坐标区底色） |
| 平滑/插值/背景功率/零行消除 | **一律不做** |
| 真实功率 | MAT 中 `P = abs(Y).^2` 原样保存，截断只作用于绘图副本（核验 C18） |
| 局部放大窗 | 含 99% 能量的最短连续区间 → 至少 11 行/15 列 → 外扩 2 格 → 延伸到导频格；**行 21–43，列 65–86** |

---

## 2. 核验记录

### 2.1 生成侧（`results/CHECKS.csv`）：**20 项，0 失败**

| ID | 名称 | 门限 | 实测 |
|---|---|---|---|
| C01 | mod_demod_inverse | ≤ 1e−12 | max\|Y_id − X\| = 0.000e+00 |
| C02 | frame_energy | ≤ 1e−12 | Σ\|X\|² = 1，Σ\|s\|² = 1 |
| C03 | pilot_time_structure | 64 脉冲 | 64 脉冲、间隔 128 采样、首脉冲串行序号 65、CP 内容全零 |
| C04 | zero_doppler_zero_delay_position | 格点外能量 ≤ 1e−6 | 峰值格 (33, 65)，格点外 0.000e+00 |
| C05 | toolbox_bulk_delay | = 7 | ChannelFilterDelay = 7；路径 1 为行 8 的单抽头 |
| C06 | bulk_delay_compensation | τ_rel = 7Δτ | 峰值格 (33, 72)，τ_rel = +3.6458 µs，格点外 0.000e+00 |
| C07 | integer_doppler_point_mass | 格点外 ≤ 1e−6，峰值行占比 100% | 峰值格 (37, 72)，占比 100.0000%，格点外 0.000e+00 |
| C08 | fractional_doppler_leakage | 峰值行不变，≥ 3 行泄漏 | 峰值行仍 37；36 行 > 0.1%；峰值行占比 40.54% |
| C09 | fractional_delay_spread | ≥ 8 个时延列 | 12 个时延列 > 0.1%；峰值列 72 |
| C10 | full_grid_energy | 有限且 > 0 | Σ\|Y\|² = 1.084553；峰值 0.0986718 @ (27, 72) |
| C11 | window_840_coverage | (0, 1] | 96.9754%（窗外 2.5761e−2 / 6.7463e−3 / 2.9574e−4） |
| C12 | local_window_coverage | ≥ 规则值 | 行 21–43、列 65–86 ⇒ 99.3363% |
| C13 | zero_rows_and_floor | \|Y\|²=0 ⇔ Y=0 | 0 精确零单元 / 0 零行 / 0 零列；6806 个非零低于下限 |
| C14 | boundary_transient | ≤ 1e−6 | 时延列 1–24 能量占比 8.808e−33 |
| C15 | path_delay_consistency | 落在物理支撑内 | 质心 = 导频格后 8.1908 采样（支撑 7.0000–23.6124 ± 7） |
| C16 | per_path_doppler_continuous | ≤ 1.2·f_max，24/24 离格 | 最大 \|ν\| = 620.9 Hz；24/24 不在整数多普勒格 |
| C17 | single_source_response | 切片完全一致 | 23×22 切片与保存的 Y 重算最大差 0.000e+00 |
| C18 | truncation_on_copy_only | 计数一致 | 6806 个非零单元被夹到下限；真实 \|Y\|² 未改动 |
| C19 | toolbox_single_path_spreads | ≥ 2 个 DD 单元 | Custom 单路径占 29 个 DD 单元，0.1494% 在整数栅格外 |
| C20 | path_support_consistency | 最强列在支撑内 | 最强时延列 73（期望 65–96）；最强多普勒行 27 |

### 2.2 交付物独立复核（`results/DELIVERED_VERIFICATION.csv`）：**10 项，0 失败**

只读已交付文件，**不重跑物理链路**，用**不同实现**重算同一统计量：

| ID | 名称 | 实测 |
|---|---|---|
| V01 | power_matches_response | 交付的 \|Y\|² 与由交付的复数 Y 重算，最大差 0.000e+00 |
| V02 | row_profile_csv | 相对差 3.937e−10（CSV 10 位有效数字的存储精度） |
| V03 | column_profile_csv | 相对差 3.478e−10 |
| V04 | delay_axis_csv | 相对差 1.000e−10（与 (列−65)·Δτ 一致） |
| V05 | local_window_rule | **暴力枚举所有连续区间**重算 ⇒ 行 21–43、列 65–86（与交付一致） |
| V06 | local_coverage | 99.3363%，与交付记录差 0.000e+00 |
| V07 | display_rule_counts | 0 个精确零、6806 个低于下限（与交付记录一致） |
| V08 | singlepath_summary_csv | 相对差 8.268e−12，峰值格逐例一致 |
| V09 | path_table_csv | 24 条路径，有效时延最大差 1.776e−15 采样 |
| V10 | figure_files | 3 张图 × (PNG/PDF/FIG) 全部存在且非空 |

---

## 3. 关键测量值（引用时可直接取用）

| 量 | 值 |
|---|---|
| 全网格 Σ\|Y\|² | 1.084553 |
| 峰值 \|Y\|² | 0.09867183862 |
| 峰值单元 | 行 27、列 72 ⇒ ν = −1406.25 Hz，τ_rel = +3.645833 µs |
| 840 格窗覆盖率 | 96.9754% |
| 局部窗覆盖率 | 99.3363% |
| 精确零单元 / 零行 / 零列 | 0 / 0 / 0 |
| 非零低于 −60 dB 的单元 | 6806 |
| 能量加权时延质心 | 导频格之后 8.1908 采样 |
| 物理路径时延（含体延迟） | 7.0000 – 23.6124 采样 ⇒ τ_rel 3.6458 – 12.2982 µs（扣除体延迟后 0.210 – 8.652 µs） |
| 逐路径多普勒（估计） | −620.9 … +534.1 Hz；24/24 不在整数多普勒格 |
| 整数多普勒单径 | 峰值格 (37, 72)，幅度 1.0，格点外能量 0 |
| 半整数多普勒单径 | 峰值行占比 40.54%，相邻行各 4.51%（相对峰值 −9.5 dB），36 行 > 0.1% |
| 分数时延单径（16 抽头核） | 12 个时延列 > 0.1%，峰值 0.568912 |

---

## 4. 交付物清单

| 文件 | 说明 |
|---|---|
| `run_tdlc_fractional_heatmap.m` | 单入口脚本（生成 → 核验 → 出图 → 写表） |
| `verify_delivered.m` | 交付物独立复核脚本 |
| `src/hm_*.m`（17 个模块） | 实现；其中 7 个逐字复制自源轮次 |
| `data/tdlc_fractional_pilot_response.mat` | 原始复数响应 Y、真实功率 P、路径表、轴向量、单径实验、核验记录、绘图数据 |
| `figures/F1_full_grid_dd.{png,pdf,fig}` | 完整 64×128 网格热力图 |
| `figures/F2_local_zoom.{png,pdf,fig}` | 局部放大热力图 |
| `figures/F3_singlepath_integer_vs_fractional.{png,pdf,fig}` | 单径整数/分数对照 |
| `results/*.csv` | 核验、路径表、剖面、单径汇总、显示规则、交付物复核 |
| `protocol/PARAMETERS.{json,md}` | 本文件与其机器可读版本 |
| `report/README_ZH.md` | 中文说明 |
| `report/CAPTIONS_ZH.md` | 开题报告图注 |

**重跑命令**

```matlab
matlab -batch "run('<WORKTREE>/channel_tdlc_fractional_heatmap_20261111/run_tdlc_fractional_heatmap.m')"
matlab -batch "run('<WORKTREE>/channel_tdlc_fractional_heatmap_20261111/verify_delivered.m')"
```
