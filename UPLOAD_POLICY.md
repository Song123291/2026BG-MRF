# UPLOAD_POLICY — 研究资产库发布规则

> 本文件是**长期规则**，不是一次性操作说明。
> 任何人（或任何 agent）要把本项目的内容放进 GitHub 仓库，都按本文件执行。
> 规则冲突时，**本文件优先于个人习惯**。

## 0. 仓库定位

| | |
|---|---|
| **是什么** | 经过筛选的**研究资产库**：代码、配置、文档、精选结果、可复现实例数据 |
| **不是什么** | 工作目录（`<WORKTREE>`，约 33 万文件 / 77 GB）的镜像 |
| **可见性** | **Public**（2026-12-08 起；此前为 Private）。公开仓库意味着任何人都能读到全部内容：凭据类内容必须 0 命中，本机路径必须脱敏 |
| **远端** | `Song123291/2026BG-MRF` |

> ⚠️ 密钥一旦进入 Git 历史，仅删除当前文件**不够**——必须清理历史并**更换密钥**。
> 所以凭据文件在**进入暂存区之前**就要拦住，不能等到 push 前才发现。

> ⚠️ **本机路径必须脱敏**：仓库自 2026-12-08 起为 Public，全部本机绝对路径已在
> 全部提交里替换为占位符（见 `SECRET_SCAN_SUMMARY.md` §4 / §8）。今后任何上传内容
> 都不得再带本机绝对路径——路径一旦进入 Git 历史，改当前文件不够，必须改写历史。

## 1. 核心原则：allowlist-first

> **先建立"可上传清单"，再上传清单中的文件；不要从整个工作目录反向排除少数文件。**

反向排除会随工作目录增长而失效：新出现的 `scratch/`、新下载的 `.p12`、新生成的
`.mat` 都会因为"没被显式排除"而混进去。allowlist 则相反——
**没被显式允许的文件一律不进仓库**，新增目录默认被挡住。

实现在 `.claude/skills/repo-publish/scripts/upload_rules.py`：
一份规则同时驱动扫描、暂存与判定，每条判定都带 `reason`，可逐条追溯。

## 2. 允许清单（顶层）

| 目录 | 允许内容 |
|---|---|
| `00_research/` | 研究档案：INDEX.json、任务卡、配置快照、判决文件、账本、引用关系表 |
| `01_algorithms/` | 算法包、算法入口、版本清单（`MANIFEST_SHA256.csv`） |
| `02_channels/` | 信道生成器、参数表、图件、验收脚本 |
| `04_experiments/` | **配置、计划、manifest、源码、报告**；不含运行产物 |
| `05_results/` | 报告、指标表、必要图件 |
| `06_references/` | **仅自撰笔记与引用信息**；不含任何第三方原文 |
| `07_documents/` | 项目文档（.md/.docx/.pptx）；不含 `_work/` 渲染区 |
| `08_tools/` | 项目运维脚本 |
| `SHARED_LITERATURE/` | 共享文献库的**自撰笔记与引用元数据**（仓库内落在 `06_references/shared_literature/`） |
| `tools/project-layout/` | 目录治理与契约复验工装（精选复制，见 §6） |
| `tools/repo-publish/` | **发布工装**：允许清单规则、扫描器、暂存器与三个复验脚本（精选复制，见 §6） |

## 3. 拒绝清单

**目录**：`项目迁移/`、`90_archive/`、`99_quarantine/`、`.btsgm_venv/`、`.agents/`、`.claude/`、
名称含 `scratch` / `cache` / `tmp` / `debug` / `__pycache__` / `_work` 的任何目录，
以及备份目录 `_bak/`。

**扩展名**：`*.pyc`、`*.log`、`*.fig`、`*.mat`、`*.zip`、`*.p12`、`*.pem`、`*.key`、
`*.crt`、`*.cer`、`*.pfx`、`*.jks`、`.env*`、`*.bak`。

**名称**：含 `credential` / `secret` / `password` / `token` / `apikey` / `access_key` 的文件名。

> 注意：`SEED_TOKENS_*.txt` / `TOKENS_*.txt` **不是凭据**，是随机种子列表
> （某些脚本的输入证据集）。它们按名称规则被默认拒绝，属于**保守而非安全判定**；
> 若将来需要纳入，应显式改规则，而不是靠"看起来不像密钥"放行。

**第三方材料**：3GPP 标准原文与抽取文本、论文 PDF——版权未确认，一律不上传。
仓库里只保留**引用信息**（标准号、版本、章节、获取方式）。

**共享文献库 `SHARED_LITERATURE/`**：只放**自撰**产物——
`00_中文整理台账/`、`02_逐篇精读笔记/`、`03_横向综合/`、`04_项目启发与映射/`、
`05_项目实测分析/`、`06_文献元数据/`、`08_逐篇深读与落地规划/` 以及库根的说明文档。
`01_论文原文/`（第三方 PDF）与 `07_抽取文本_辅助/`（第三方抽取文本）**一律拒绝**——
它们不是"我们的笔记"，只是别人的文章换了个后缀。仓库内这些自撰产物落在
`06_references/shared_literature/`（源目录到仓库目录的重定位由
`build_stage.py` 的 `PATH_MAP` 负责，清单同时记录源路径与落地路径）。

## 4. 体积规则

| 单文件大小 | 处置 |
|---|---|
| ≤ 5 MB | 允许进入普通 Git |
| 5 MB – 100 MB | **LFS_CANDIDATE**：先出 LFS 方案，经确认后才提交 |
| > 100 MB | 拒绝（GitHub 对普通 Git 对象的硬限制） |

单次 push 另有 2 GB 上限，仓库总量应有意识控制。
> 需要保留的大型 `.mat` / `.csv` 应放**专门的私有对象存储**，
> 仓库里只保存 manifest、大小、哈希与获取说明。

## 5. 停止条件（发现即停止，不得 push）

1. 任何疑似密钥或访问令牌（文件名或内容）；
2. 不确定是否可以交给 GitHub 服务的第三方资料；
3. 大型二进制数据没有明确的 LFS 或外部存储方案；
4. 文件分类存在无法判断的情况；
5. 暂存区仍然含有 `项目迁移/`、quarantine、虚拟环境或 scratch 内容。

## 6. 为什么 `tools/` 下有两个例外

本地 `.claude/` 整体不上传（它含个人 agent 工具链）。但下面两套 skill 里的
**规则与复验工装**是本库自身结论的可复验依据——没有它们，仓库里的契约声明与
发布声明无法被第三方重新验证。因此**精选复制**到 `tools/`：

| 精选复制 | 内容 | 支撑的仓库声明 |
|---|---|---|
| `tools/project-layout/` | 目录治理规则、`verify_contracts.py`、索引重建脚本 | 各目录的 `*_index.csv` 与契约记录 |
| `tools/repo-publish/` | `upload_rules.py`（**唯一规则源**）、扫描器、暂存器、`verify_manifest.py` 等 | `UPLOAD_MANIFEST.csv`、`UPLOAD_POLICY.md`、`EXCLUSION_SUMMARY.csv` |

副本是**快照**，权威副本仍在本机工作树；本轮修掉的三个工装缺陷也随副本一起发布，
使仓库自身携带可运行的复验工具。

## 7. 上传流程

```
1  只读扫描    upload_scan.py --mode inventory   → inventory.csv / exclusion_summary.csv
2  建暂存区    build_stage.py                     → 只复制 ALLOW 文件，生成 UPLOAD_MANIFEST.csv
3  敏感扫描    upload_scan.py --mode secrets      → 内容级密钥/本机路径/邮箱扫描
4  建 Git 规则 .gitignore / .gitattributes / UPLOAD_POLICY.md / README.md
5  本地验证    git diff --cached --check；单文件体积；密钥复扫；manifest 自校验
6  分批提交推送 小而有意义的提交；大文件先出 LFS 方案
7  远端验证    干净临时目录克隆 → 比对 UPLOAD_MANIFEST.csv 的数量与 SHA-256
               → 复跑密钥扫描 → 确认仓库可见性（当前为 Public）→ 记录最终 commit SHA
```

**第 1 步只读**：扫描不得修改工作目录。
**第 2 步之后原目录保持不变**：暂存区是副本。

## 8. 长期禁令

- ❌ 禁止在工作目录里 `git init` / `git add -A`；
- ❌ 禁止把 token、密码、密钥写进脚本、日志或任何被提交的文件；
- ❌ 禁止擅自修改远端仓库可见性；
- ❌ 禁止扩大 GitHub 应用对仓库的访问范围；
- ❌ 禁止为了让检查通过而修改历史清单或补造缺失文件。

## 9. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-20 | 建立本规则与 `repo-publish` 工装；首次发布研究资产库 |
| 2026-12-02 | 允许清单新增 `SHARED_LITERATURE/`（仅自撰笔记与引用元数据）；拒绝清单新增 `*.bak` 与 `_bak/`；发布工装新增 `PATH_MAP`（共享文献库 → `06_references/shared_literature/`）；`tools/` 下新增 `repo-publish` 精选副本（见 §6） |
| 2026-12-08 | 仓库可见性为 Public；全部提交里的本机绝对路径替换为占位符并重写历史（见 `SECRET_SCAN_SUMMARY.md` §8） |

## 10. 相关

- `.claude/skills/repo-publish/SKILL.md` —— 发布流程的可执行说明
- `UPLOAD_MANIFEST.csv` —— 本次发布逐文件清单（路径／字节／SHA-256／来源）
- `EXCLUSION_SUMMARY.csv` —— 按规则汇总的排除清单
- `SECRET_SCAN_SUMMARY.md` —— 敏感信息扫描结果（只记数量，不含样本）
