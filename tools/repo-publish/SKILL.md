---
name: repo-publish
description: >-
  把工作目录整理成可发布的研究资产库——allowlist-first 筛选、暂存区构建、
  凭据扫描、体积与 LFS 决策、Git 规则、分批提交、远端克隆验证。
  Triggers: 上传、上传到 GitHub、push、发布、仓库、repo、git add、
  提交到仓库、私有仓库、research library、资产库、LFS、
  密钥扫描、secrets scan、凭据、credential、.p12、.pem、token、
  暂存区、staging、upload manifest、排除清单。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash
---

# 研究资产库发布

> **2026-12-08 注**：本仓库已为 **Public**。下文以"私有仓库"为默认目标的表述是本工装的
> 通用约定，**可见性由仓库所有者决定**；公开仓库下"本机路径脱敏"是硬前提。

## 0. 定位

本 Skill 管**怎么把工作目录变成一个能放进 GitHub 私有仓库的精选资产库**。

它不判断研究结论，不改算法代码，不删工作目录里的任何东西。

> **allowlist-first：先建立"可上传清单"，再上传清单中的文件。**
> 不要从整个工作目录反向排除少数文件——反向排除会随目录增长而失效。

## 1. 铁律

1. **不在工作目录里 `git init`，绝不在工作目录里 `git add -A`。**
   仓库建在**暂存区**，暂存区是副本。
2. **凭据文件不进暂存区**——在进入暂存区**之前**就拦住。
   密钥一旦进入 Git 历史，仅删除当前文件不够：必须清理历史**并更换密钥**。
3. **私有仓库不是密钥保险箱。** 它只限制访问者。
4. **大文件不进普通 Git**：单文件 > 5 MB 先出 LFS 方案；
   > 100 MB 是 GitHub 硬限制；单次 push 另有 2 GB 上限。
5. **扫描不通过就不 push。** 停止条件见 `UPLOAD_POLICY.md` §5。
6. **不上传第三方原文**（标准、论文 PDF），只上传引用信息与自撰笔记。

## 2. 流程

```powershell
$PY = "<USER>\.venv-html-to-docx\Scripts\python.exe"   # 本机无系统 Python
$S  = "<WORKTREE>\.claude\skills\repo-publish\scripts"

# 1 只读扫描（不改工作目录）
& $PY -I "$S\upload_scan.py" --mode inventory --root "<WORKTREE>" --out "<WORKTREE>\.upload-work"

# 2 建暂存区（只复制 ALLOW 文件）
& $PY -I "$S\build_stage.py" --root "<WORKTREE>" --stage "<STAGE>"

# 3 暂存区敏感扫描
& $PY -I "$S\upload_scan.py" --mode secrets --dir "<STAGE>" --csv "<STAGE>\_work\secrets_findings.csv"

# 4 建 Git 规则（.gitignore / .gitattributes / UPLOAD_POLICY.md / README.md）

# 5 本地验证
git -C "<STAGE>" diff --cached --check
git -C "<STAGE>" ls-files | wc -l

# 6 分批提交并推送
# 7 远端验证：干净目录克隆 → 比对 UPLOAD_MANIFEST.csv 的数量与 SHA-256
```

## 3. 判定规则在哪

`scripts/upload_rules.py` 是**唯一**规则源，扫描、暂存、判定都用它。
改规则只改这一处。

| 规则 | 内容 |
|---|---|
| `ALLOW_DIRS` | 允许的顶层目录（`00_research` … `08_tools`） |
| `DENY_DIRS` | 整目录拒绝（`项目迁移` / `90_archive` / `99_quarantine` / 虚拟环境 / Agent 配置） |
| `DENY_DIR_NAME_PARTS` | 名称含 `scratch`/`cache`/`tmp`/`debug`/`__pycache__`/`_work` 的目录 |
| `DENY_EXTS` | `.pyc` `.log` `.fig` `.mat` `.zip` `.p12` `.pem` `.key` `.crt` `.cer` `.pfx` `.jks` `.env*` |
| `DENY_NAME_PARTS` | 名称含 `credential`/`secret`/`password`/`token`/`apikey`/`access_key` |
| `MAX_FILE_BYTES` | 5 MB——超过则判 `LFS_CANDIDATE`，需先出 LFS 方案 |
| `THIRD_PARTY_DIR_PARTS` | `standards` / `standard` / `refs` / `reference_algorithms` |

每条判定都带 `reason`，可逐文件追溯。改规则要同时更新
`UPLOAD_POLICY.md`，两处不一致以 `upload_rules.py` 为准并**立即修正文档**。

## 4. 产出物

| 文件 | 作用 |
|---|---|
| `.upload-work/inventory.csv` | 工作目录全量清单（路径／大小／扩展名／mtime／SHA-256／分类／决定／理由）——**不提交**，太大 |
| `.upload-work/exclusion_summary.csv` | 按规则汇总的排除清单——提交为 `EXCLUSION_SUMMARY.csv` |
| `UPLOAD_MANIFEST.csv` | 暂存区逐文件清单（路径／字节／SHA-256／来源）——**提交**，是远端验证的比对基准 |
| `SECRET_SCAN_SUMMARY.md` | 敏感扫描结果（只记数量，不含样本）——提交 |
| `UPLOAD_POLICY.md` | 长期规则——提交 |
| `README.md` | 仓库入口——提交 |

**含样本的扫描结果不进仓库**（`secrets_findings.csv` 已被 `.gitignore` 排除）。

## 5. 停止条件

发现以下任何一条，**立即停止，不 push**：

1. 疑似密钥或访问令牌（文件名或内容）；
2. 不确定能否交给 GitHub 服务的第三方资料；
3. 大型二进制没有明确的 LFS 或外部存储方案；
4. 文件分类无法判断；
5. 暂存区仍含 `项目迁移/`、quarantine、虚拟环境或 scratch 内容。

## 6. 认证

推送需要**已授权的 GitHub 连接**。本机当前**没有** `gh` CLI、没有 credential helper、
没有 GitHub SSH 私钥——认证由研究者提供，**不得**把 token 写进脚本、日志或文件。

## 7. 远端验证（push 之后必做）

1. 在**干净临时目录**克隆；
2. 比对 `UPLOAD_MANIFEST.csv` 的文件数量与**逐文件 SHA-256**；
3. 复跑密钥扫描；
4. 确认仓库可见性（**Private / Public**，以所有者设定为准）；
5. 记录：最终 commit SHA、文件数、总大小、排除目录、LFS 文件、验证结果。

## 8. 相关

- `project-layout` —— 目录治理与契约复验（发布的是它治理过的树）
- `UPLOAD_POLICY.md` —— 仓库内的长期规则副本
