# SECRET_SCAN_SUMMARY — 敏感信息扫描结果

> 扫描对象：暂存区 `<STAGE>`（上传内容的唯一来源）
> 扫描时间：2026-12-02
> 扫描器：`.claude/skills/repo-publish/scripts/upload_scan.py --mode secrets`
> 补充扫描：Office 档案逐部件解包扫描（补上"文本扫描器不读 ZIP 容器内部"这一缺口）
> **本报告只记录数量与类别，不含任何样本内容。**

## 1. 结果

| 类别 | 命中 | 判定 |
|---|---:|---|
| 私钥/证书内容块（`BEGIN … PRIVATE KEY` / `CERTIFICATE`） | **0** | 通过 |
| GitHub 令牌（`ghp_*` / `github_pat_*`） | **0** | 通过 |
| AWS 访问密钥（`AKIA*`） | **0** | 通过 |
| `api_key` / `password` / `secret` / `access_token` 赋值 | **0** | 通过 |
| `Authorization: Bearer/Basic` 头 | **0** | 通过 |
| OpenAI 风格密钥（`sk-*`） | **0** | 通过 |
| **ZIP 容器内部**（7 个 Office 档案 / 491 个部件） | **0** | 通过 |
| SSH 身份写法（`git@<host>`） | 0 | 本仓库自己的远端地址在文档里写作 `git@<host>`（见 §5），不构成字面量命中 |
| 邮箱地址 | 1 | **第三方论文脚注中已公开的作者邮箱**，见 §2.1 |
| **本机绝对路径** | 36 处（81 个路径串 / 12 个文件） | 见 §4 —— 已判定为可接受，但**公开化前必须处理** |

**扫描覆盖**：11,092 个文本文件 + 7 个 Office 档案（491 个内部部件）。
二进制图片（PNG/JPG）不做内容扫描，只做文件名判定。

**凭据类文件名复查**（`*.p12` `*.pem` `*.key` `*.crt` `*.cer` `*.pfx` `.env*`
`*credential*` `*secret*` `*password*` `*token*`）：暂存区**零命中**
（唯一匹配项是本扫描器自身的 `_work/secrets_findings.csv`，已被 `.gitignore` 排除）。

## 2. 逐条判定

### 2.1 邮箱地址 1 处

| 位置 | 性质 | 处置 |
|---|---|---|
| `06_references/shared_literature/08_逐篇深读与落地规划/LIT-E-015_Wang2026_深度精读与落地规划.md` | 该文首页脚注中**六位作者的邮箱依次列出**，笔记引用它是为了证明"同一行作者串混用两种姓名顺序"（`Wang Xing`/`Jinglin Shi` 名在前，`Yiqing Zhou`/`Chong Zhang`/`Shuo Zhou` 姓在前）——这是书目登记冲突的**证据**，不是随手抄录的联系方式 | **保留**。该邮箱本身已随论文公开；Private 仓库不新增暴露面；删掉会毁掉 X-86/N-57 的判据 |

> 2026-11-20 那一版此栏为 0。新增的 1 处**不是本人邮箱**，
> 是第三方论文中已公开的作者邮箱，且只在**我们自己的笔记**里出现一次。

### 2.2 SSH 身份写法 0 处

本仓库自己的远端地址（`git@<host>` 形式）在文档中写作**带尖括号的形式**，
既不构成邮箱，也不是完整标记 ⇒ 命中 0。

## 3. 原始工作目录里的敏感文件

工作目录中确实存在凭据类文件，**全部位于默认拒绝目录内**，从未进入暂存区：

| 文件 | 性质 | 所在目录 |
|---|---|---|
| `matlabPkey.p12` | MATLAB 首选项密钥 | `项目迁移/experiments/*/prefs/` |
| `thisMatlab.pem` | MATLAB 本地许可校验证书 | `项目迁移/experiments/*/prefs/`、`99_quarantine/migration_trash_20261010/MathWorks/` |

这两类由 `项目迁移/` 与 `99_quarantine/` 的整目录拒绝规则挡下——这正是
allowlist-first 的价值：新增的 `prefs/` 目录不需要额外规则也不会漏进来。

> `SEED_TOKENS_*.txt` / `TOKENS_*.txt` **不是凭据**，是随机种子列表
> （部分脚本的输入证据集）。它们按名称规则被默认拒绝，属保守判定。

## 4. 36 处本机路径泄漏：按驱动盘分性质

| 路径串 | 数量 | 出现位置 | 性质 | 处置 |
|---|---:|---|---|---|
| `<WORKTREE>\...` | 72 | `07_documents/开题报告/*/export_manifest.json`、`export_verification.json`、`sr_figures_fix.diff`、`00_research/runs/*/tools/write_handover.py`、`02_channels/.../PARAMETERS.json`、`tools/project-layout/scripts/*.py`、`tools/repo-publish/scripts/upload_scan.py` | **功能性 + 证据**：脚本据此重建 C 盘目录联接；导出清单记录图件的实际落盘位置；发布工装的用法示例。改写即失真 | 保留 |
| `<LIBRARY>\papers\...` | 8 | `06_references/shared_literature/06_文献元数据/*.json` | **第三方文献库的位置**：只暴露论文文件名（论文标题本身已公开），不含论文内容 | 保留 |
| `C:\Users\<本机账号>\...` | 6 | 同上两个 JSON、`tools/repo-publish/SKILL.md`（本机 Python 解释器路径）、本文件 | 本机 Windows 账号名 + 桌面上的第三方 PDF 文件名 + 本机虚拟环境路径。账号名在 2026-11-20 那一版就已在基线里，PDF 文件名是公开的论文标题 | 保留（Private 仓库） |

**公开化（改可见性为 Public）前必须处理**：把上表三类路径替换为占位符
（`<WORKTREE>` / `<LIBRARY>` / `<USER>`），再按 §3 的方式重写 Git 历史。
路径一旦进入 Git 历史，仅删除当前文件**不够**。

## 5. 工具的自匹配（已修）

发布工装一旦被精选复制进仓库（`tools/repo-publish/`），**工具会读到自己的源码**，
于是把自己的模式定义当成了命中：

| 工具 | 自匹配的东西 | 表现 |
|---|---|---|
| `upload_scan.py` | PEM 证书标记的**字面量**、注释里的远端地址字面量 | `certificate_block` / `ssh_identity` 假阳性 |
| `verify_stage.py` | 冲突标记的**字面量**（子串检查，不要求行首） | 把自己报成"含冲突标记的文件" |

两处都是**假阳性**，但会永远挂在每次发布的报告里，让"凭据 0 命中 / 冲突标记 0"这句话失真。

处置：模式标记一律**由片段拼装**，源码里不再出现完整字面量；
另加**负控**（造一段真证书 + 真私钥 + 真 GitHub 令牌）确认检测能力未被削弱——
三项仍全部命中。修复后两个工具**自扫均 0 命中**。

> 教训：**工具自己进了被检查的范围，就必须保证工具不把自己当命中**。
> 这类缺陷只有在"把工具本身也发布出去"之后才会暴露。

## 6. 判定

- 凭据类命中 **0**，停止条件（`UPLOAD_POLICY.md` §5.1）**未触发**；
- 第三方材料只有**引用信息与自撰笔记**，论文 PDF 与标准原文均在暂存区之外（§5.2 未触发）；
- 大文件全部落在 LFS_CANDIDATE，未进普通 Git（§5.3 未触发）；
- 暂存区不含 `项目迁移/`、quarantine、虚拟环境或 scratch 内容（§5.5 未触发）。

**结论：允许推送。**
