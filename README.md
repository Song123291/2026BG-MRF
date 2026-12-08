# 2026BG+MRF — 研究资产库

BG+MRF（贝叶斯先验 + 磁场正则化先验）稀疏信道估计课题的**精选研究资产库**。

> 本仓库是**经过筛选的研究资产库**，不是本地工作目录（33 万文件 / 77 GB）的镜像。
> 发布规则见 [`UPLOAD_POLICY.md`](UPLOAD_POLICY.md)。

## 仓库里有什么

| 目录 | 内容 |
|---|---|
| `00_research/` | **研究档案（唯一事实源）**：`INDEX.json`（结构化状态）、算法基线表、实验注册表、验证账本、未决问题、各轮次的任务卡与配置快照、契约复验台账 |
| `01_algorithms/` | 可移植算法包：`bgmrf` / `gmd_gamp_sbl` / `gmd_prior_uamp` / `hb_prior_uamp` / `nig_prior_uamp` / `pc_prior_uamp`，统一 API 与自检入口，附 `MANIFEST_SHA256.csv` |
| `02_channels/` | 信道模型族：TDL-C 合成、整数时延-多普勒网格、分数网格、多普勒扩展、NTN/CDL-B 物理场景，以及生成器、参数与图件 |
| `04_experiments/` | 未登记轮次：配置、计划、manifest、源码与报告（不含运行产物） |
| `05_results/` | 对外结果：指标表、报告、必要图件 |
| `06_references/` | 文献与标准的**引用信息**（第三方原文不上传，版权未确认）；`shared_literature/` 下是共享文献库的**自撰**精读笔记与横向综合 |
| `07_documents/` | 开题报告、开题答辩 PPT、执行指令与研究建议 |
| `08_tools/` | 项目运维脚本（冻结检查、清单对账等） |
| `tools/project-layout/` | 目录治理与**契约复验工装**（本库结论的可复验依据） |
| `tools/repo-publish/` | **发布工装**：允许清单规则、扫描器、暂存器与复验脚本（本库发布声明的可复验依据） |

## 本机路径占位符

本仓库公开，脚本、清单与文档里的**本机绝对路径**已全部替换为占位符（2026-12-08，含全部历史）。

| 占位符 | 含义 |
|---|---|
| `<WORKTREE>` | 本地工作目录根 |
| `<STAGE>` | 发布暂存区 |
| `<ROLLBACK_CLONE>` | 清理前的本地克隆 |
| `<USER>` | 本机用户目录 |
| `<LIBRARY>` | 第三方文献库根 |
| `<PRIOR_ROOT>` | 旧项目根 |
| `<MATLAB>` | MATLAB 安装根 |
| `<TMP>` | 临时目录 |

复现某个轮次前，请把这些占位符替换成你机器上的实际路径。

## 目录治理规则

整个工作目录按**内容类别**编号归档（`00_research` … `08_tools`），
运行产物与临时内容分离（`90_archive/` 归档、`99_quarantine/` 待确认删除区）。
完整说明见 [`docs/LAYOUT.md`](docs/LAYOUT.md)。

**搬动目录时必须留兼容联接**：历史轮次的 `source_sha256.csv` 记的是绝对路径，
脚本里也写死了自身目录；直接搬目录等于推翻冻结哈希。
项目做法是"搬走 + 旧位置留 Junction / 硬链接"，绝不批量改源码路径。

## 复现与验证

### 冻结契约复验

```powershell
python tools\project-layout\scripts\verify_contracts.py --root <工作树根>
python tools\project-layout\scripts\selftest_verify_contracts.py
```

复验器按**表头选路径列**（有些清单同时有 `directory` 与 `absolute_path` 两列，
按位置取列会去哈希目录，报出成百上千条假失败）。
回归测试带 `--against-old` 模式：把旧规则塞回去时**必须失败**，否则测试不算在验东西。

### 整理前后契约对账

```powershell
python tools\project-layout\scripts\diff_contract_rounds.py --before <前> --after <后>
```

判据是**整理有没有改变任何契约**，不是"失败能不能清零"。

### 索引重建

```powershell
python tools\project-layout\scripts\update_indexes.py --root <工作树根>
```

各目录的 `*_index.csv` 由脚本从**磁盘实际状态**生成，不手写生成物。

### 发布清单的复验

```powershell
python tools\repo-publish\scripts\verify_manifest.py --dir . --manifest .\UPLOAD_MANIFEST.csv
```

`UPLOAD_MANIFEST.csv` 记录每个文件的**路径、字节数与 SHA-256**，
复验脚本逐文件重算哈希并与清单比对（缺失 / 多余 / 哈希不符都会报出来）。
允许清单的**唯一规则源**是 `tools/repo-publish/scripts/upload_rules.py`，
扫描、暂存与判定共用它；改了它就要同时改 `UPLOAD_POLICY.md` 并重新发布。

## 当前状态摘要

| 项 | 值 | 事实源 |
|---|---|---|
| 登记实验 | 13（VERIFIED 11 / EXECUTED 2） | `00_research/INDEX.json` |
| 登记结论 | 20 | `00_research/INDEX.json` |
| 算法基线 | 4 | `00_research/INDEX.json` |
| 冻结契约记录 | 17,839 条 | `00_research/layout/contracts_after_shared_library_20261130.csv` |
| 契约 PASS | 17,738 | 同上 |
| 契约 FAIL（历史遗留，登记而不修复） | 101（登记 103 条，其中 2 条已在修复后复验） | `00_research/layout/historical_contract_issues.csv` |
| 未决问题 | 15 条 OPEN（共登记 21 条，6 条已关闭） | `00_research/OPEN_ISSUES.md` |

契约失败全部是**历史遗留**：89 条是历史轮次源码漂移，14 条指向已消失的系统临时文件。
处置纪律见 `00_research/OPEN_ISSUES.md` **OI-009**：
不改判 PASS、不改写旧清单、不补造缺失文件。

> 索引类数字的唯一事实源是 `00_research/INDEX.json`（最近更新 2026-11-27）；
> 本表是它的快照，**不要手改本表去改档案状态**。

## 引用

本课题涉及 3GPP TR 38.811 / TR 38.901 与多篇已发表论文。
标准与论文**原文不在本仓库**（版权未确认），仓库只保留引用信息与自撰笔记；
需要原文请按引用信息自行获取。

## 许可

代码与文档版权归作者所有。仓库为 **Public**（2026-12-08 起）。
