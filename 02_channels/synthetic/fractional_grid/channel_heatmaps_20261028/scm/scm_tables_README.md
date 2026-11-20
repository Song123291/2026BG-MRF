# `scm/` 目录说明与已知缺陷

本目录是 2026-10-28 第二轮补做的 **3GPP 簇模型（TR 38.901 V18.0.0 clause 7.5
快速衰落子集）** 实现。场景由用户选定：**UMi-street canyon, NLOS**。

## 文件

| 文件 | 作用 |
|---|---|
| `build_scm_dd_channel.m` | 生成器：clause 7.5 Step 4–11 + (7.5-25) 多普勒 → 64×128 DD 图 |
| `run_scm_figures.m` | 入口：3 个配置 + 空间变异扫掠 → 图 / MAT / CSV / 检查记录 |
| `verify_scm_dd_channel.m` | 独立复核：维度、能量、整数多普勒索引、非零位置、窗外能量占比 |
| `scm_check_table_values.m` | **把用到的 21 个规范数值逐条回查到规范文本抽取**（21/21 PASS） |
| `scm_probe_angle_formula2.m` | (7.5-9)/(7.5-14) 的 8 种可读读法的集合比较（各读法差 < 3%） |
| `scm_probe_angle_formula.m` | 早期版本（按“簇均值展宽”口径），保留作过程记录 |
| `scm_validate_formulas.m` | 早期版本的公式判别脚本（用旧口径），保留作过程记录 |
| `tables/` | 规范 PDF 的 `-table` 文本抽取 + `PROVENANCE.md`（含 SHA-256 与抽取命令） |
| `scm_parse_7_5_6.m` / `scm_parse_docx.m` | 由解析脚本生成的表 7.5-6 CSV（见下方缺陷说明） |
| `scm_table_7_5_6.csv` 等 | 上述解析脚本的产物 |

## 表 7.5-6 的两套解析与它们的关系

`scm_parse_7_5_6.m` 从 PDF 的 `-table` 抽取程序化生成 `scm_table_7_5_6.csv`
（无手抄数值）；`scm_parse_docx.m` 从 **3GPP 官方 .docx**（`38901-i00.zip`，
SHA-256 `834a47fdb3d41699d3b27c822a6ab468ce242a320bce1adc7717971875355498`，
成员 `38901-i00.docx`）直接读 `<w:tbl>`，生成
`tables/scm_umi_nlos_from_docx.csv`（34 行）与 `scm_table_7_5_6_from_docx.csv`。
**Table 7.5-6 Part-1/2/3 = docx 表 21 / 22 / 23**（UMi-street canyon NLOS = Part-1 第 4 列）。

**两者的一致性**：把生成器 `build_scm_dd_channel.m` 的字面值按 **fc = 3500 MHz 代入求值**
（规范写的是隐式乘法 `-0.24 log10(1+fc)`，要先补 `*`），再与 .docx 的值逐条比较，
**28 项（18 个字面值 + 10 对非对角互相关）0 差异**，
其中包含本轮自己修正过的 lgZSA 标准差 `-0.07*log10(1+fc)+0.41`。

**两个来源都取不到的东西**：四个互相关标签的第二个字（`ASD vs ?` / `ASA vs ?` /
`DS vs ?` / `SF vs ?`，即与 ZSD 的互相关）用的是 Symbol 字体字符，
**PDF 文本层与 .docx 都没有该字符**，不可恢复。本轮 **NLOS 且不建模 ZSD**，
故这些值不参与计算（UMi NLOS 列里它们是 N/A）。

**Table 7.4.1-1 在 .docx 里是图片**（文档含 94 个 drawing），所以阴影衰落标准差
7.82 dB 只能从 PDF 文本层取（已由 `scm_check_table_values.m` 回查）。

**PDF 解析的两个已知陷阱**（20261027 轮的 `TRL_SOURCE_NOTE.md` 已记录同类问题）：
`-layout` 模式的行**整体错位一行**（本轮据此把 lgZSA 标准差读错过一次，
由"逐条回查规范文本"抓出）；`-table` 模式会丢失横向合并单元格的边界
（`See Table 7.4.1-1` 这类被拉开的合并单元格无法从文本恢复 ⇒ 解析器必须**报错而不是猜**，
.docx 的 `<w:gridSpan>` 给出精确结构）。
**表 7.5-6 只能用 `-table` 模式或 .docx 读。**

> 复现用：`scm/refs/38901-i00.zip`（1.9 MB）保留在目录内，使抽取可离线重跑；
> `scm_parse_docx.m` 解包到系统临时目录，工作副本不会留在交付目录里。
