# PUSH_RECORD — 发布记录

> 本文件记录**把工作目录发布到 GitHub 私有仓库**这一次动作的事实。
> 长期规则见 [`UPLOAD_POLICY.md`](UPLOAD_POLICY.md)，敏感扫描见
> [`SECRET_SCAN_SUMMARY.md`](SECRET_SCAN_SUMMARY.md)，逐规则排除统计见
> [`EXCLUSION_SUMMARY.csv`](EXCLUSION_SUMMARY.csv)。

## 1. 本次发布

| 项 | 值 |
|---|---|
| 日期 | 2026-12-02 |
| 远端 | `https://github.com/Song123291/2026BG-MRF.git`（**Private**） |
| 分支 | `main`（本次新建，远端此前无任何提交） |
| **跟踪文件** | **11,489**（11,456 个 ALLOW 文件 + 24 个精选副本 + 9 个仓库脚手架文件） |
| **仓库内总大小** | **197.1 MB**（`UPLOAD_MANIFEST.csv` 逐条累计） |
| 工作树 ALLOW 集合 | 11,456 文件 / 194.0 MB |
| 精选副本 | `tools/project-layout/` 15 个 + `tools/repo-publish/` 9 个 |
| 提交批次 | 内容 4 次（共享文献库 / 研究档案 / 轮次与文档 / 发布工装与清单）+ 推送记录 + 工具链补齐 |

> 内容提交 `9c28291b4473d34bc68b35bddf71dd23989f3baa` 承载了全部研究内容
> （11,479 个文件），已由干净克隆逐文件复验；其后两次提交只加了推送记录与
> 发布工装本身，复验用同一套命令（见 §4）。

## 2. 认证

本机**没有** `gh` CLI、没有显式配置的 credential helper、没有 GitHub SSH 私钥——
但 **Git Credential Manager 已安装**，其中存有 `github.com` 的有效凭据，`git` 通过它完成认证。

**凭据从未写入任何文件、脚本或日志**。2026-11-20 那次之所以卡住，
是因为当时判定"本机无凭据"——而当时的依据只查了"有没有装 credential helper"，
没查"helper 里有没有条目"。（那一版的 `AUTH_REQUIRED.md` 已随之删除；
若日后 GCM 被清理，三条路径仍然有效：`gh auth login` / PAT / SSH。）

## 3. 排除内容

工作树共 **336,456 个文件被拒**、**10 个文件判为 LFS 候选**、**11,456 个文件放行**。

| 被拒目录 | 文件 | 字节 | 说明 |
|---|---:|---:|---|
| `项目迁移/` | 318,896 | 81,740,659,743 | 冻结生产件 `current_program_r2` 与 176 个历史轮次（76.1 GiB） |
| `99_quarantine/` | 12,377 | 418,054,628 | 待确认删除区 |
| `.btsgm_venv/` | 3,114 | 100,170,445 | Python 虚拟环境（含绝对路径与第三方包） |
| `.claude/` | 68 | 521,133 | 本地 Agent 配置与个人 Skill（`project-layout` 与 `repo-publish` 另作精选复制） |
| `.agents/` | 65 | 488,865 | Agent 工具配置 |
| `90_archive/` | 53 | 1,027,046 | 被取代的版本归档区 |

被拒的第三方材料：共享文献库的 `01_论文原文/`（30 个第三方 PDF）、
`07_抽取文本_辅助/`（172 个第三方抽取文本）、`_bak/`（18 个备份）、
`06_references/` 下的标准原文与抽取文本、194 个散落的 PDF。

**LFS_CANDIDATE（10 个，均未进仓库，合计 238.8 MB）**

| 大小 | 路径 |
|---:|---|
| 99.8 MB | `00_research/inventory/publish/working_tree_inventory.csv` |
| 65.3 MB | `00_research/inventory/files.csv` |
| 19.3 MB | `00_research/runs/EXP-20261122-NTN-PCVARIANTS/results/pc_round_all.csv` |
| 12.1 MB | `00_research/inventory/duplicates.csv` |
| 10.0 MB | `07_documents/开题答辩PPT/src1.pptx` |
| 8.3 MB | `00_research/layout/refscan.json` |
| 6.9 MB | `00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/results/per_round_all.csv` |
| 5.9 MB | `00_research/runs/EXP-20261122-NTN-CFORESID/results/per_case_all.csv` |
| 5.7 MB | `00_research/layout/contracts_after.csv` |
| 5.5 MB | `00_research/layout/contracts_before.csv` |

> 其中 **3 个是 NTN 轮次的逐案例证据表**（PCVARIANTS / FAIRNESS-AUDIT / CFORESID）——
> 结论在仓库里，逐案例原始表不在。需要它们时应走 LFS 或外部对象存储，
> **不要**为省事直接提交（普通 Git 单文件上限 5 MB / GitHub 硬限制 100 MB）。

## 4. 推送后的远端验证

```powershell
git clone --depth 1 https://github.com/Song123291/2026BG-MRF.git <干净目录>
python tools\repo-publish\scripts\verify_manifest.py --dir <干净目录> --manifest <干净目录>\UPLOAD_MANIFEST.csv
```

| # | 检查 | 内容提交 `9c28291` 的实测结果 |
|---|---|---|
| 1 | 在干净临时目录克隆 | `git clone --depth 1` 成功，11,479 个文件落盘 |
| 2 | 克隆 HEAD 与推送 HEAD 一致 | 均为 `9c28291b4473d34bc68b35bddf71dd23989f3baa` |
| 3 | `UPLOAD_MANIFEST.csv` 文件数量 | 清单 11,479 条 / 磁盘 11,479 个，**MISSING 0、UNEXPECTED 0** |
| 4 | **逐文件 SHA-256** | **11,479 / 11,479 全部一致，HASH MISMATCH 0** |
| 5 | 复跑敏感扫描（文本） | 凭据类 **0**；本机路径 35 处、SSH 身份 2 处、邮箱 1 处——与暂存区**完全相同** |
| 6 | 复跑敏感扫描（Office 档案内部） | 7 个档案 / 491 个部件，**0 命中** |
| 7 | 凭据类文件名复查 | 仅命中 `SECRET_SCAN_SUMMARY.md` 自身（有记录的例外，不含样本） |
| 8 | `_work/`（含样本的扫描明细） | **不在克隆中** |
| 9 | 仓库可见性 | 匿名访问 `api.github.com/repos/...` → **404**；用户主页 → 200 ⇒ 仍为 **Private** |
| 10 | 暂存副本 vs 工作树源文件 | 11,471 份**逐字节一致**，0 差异、0 源缺失 |

后续两次提交（推送记录、发布工装补齐）按同一套命令复验，
结果同样是 MISSING 0 / UNEXPECTED 0 / HASH MISMATCH 0。

## 5. 本轮修掉的四个缺陷

| 缺陷 | 后果 | 处置 |
|---|---|---|
| `finalize_manifest.py` 跳过清单自身行 | `verify_manifest.py` 把 `UPLOAD_MANIFEST.csv` 判为 UNEXPECTED → 门永远 FAIL | 改为写入自身行（SHA 留空表示"只校验存在"），并迭代写入直到文件大小自洽 |
| `_work/secrets_findings.csv` 被纳入跟踪 | **含样本的扫描明细进了仓库**，违反本仓库自己的策略 | 取消跟踪（`.gitignore` 排除它，但对**已跟踪**文件无效），克隆中已确认不存在 |
| 暂存区重建脚本用 `*` 通配符还原脚手架 | `.gitignore` / `.gitattributes` 是点开头文件，**被静默丢弃** | 脚本改为按名还原并补 `rm -rf` |
| 扫描器与冲突标记检查器把**自己的模式源码**当命中 | 发布工装进仓库后，"凭据 0 命中"与"冲突标记 0"永远假阳性 | 模式标记一律由片段拼装，源码里不再出现完整字面量；另加负控（真证书 / 真私钥 / 真令牌 / 真冲突标记）确认检测能力未被削弱 |

> 第三个缺陷值得单记一笔：它**不会报错**，只会让两个 Git 规则文件悄悄从暂存区消失。
> 这类"看起来成功了"的静默失败，只有靠推送前的"清单 vs 磁盘"逐条比对才抓得到。
> 第四个缺陷同理：**工具自己进了被检查的范围**，就必须保证工具不把自己当命中——
> 而且这类缺陷只有在"把工具本身也发布出去"之后才会暴露。

## 6. 2026-12-08 库体积清理（历史重写 + 强推）

| 项 | 值 |
|---|---|
| 触发 | 库体积超过 100 MB（Git 包 95.14 MiB ≈ 99.8 MB） |
| 范围 | 中间验证产物 / 重复副本 / 作废的 V1 复现：**1,283 文件 / 48.18 MB** |
| 结果 | 包体积 **95.14 → 76.75 MiB**；文件 11,491 → 10,209；提交数不变（22） |
| 方式 | `git filter-branch --index-filter 'git rm -r --cached …'` 把被删路径从全部 22 个提交清除，再 `--force-with-lease` 强推 `main` |
| 清单 | `UPLOAD_MANIFEST.csv` 同步删行并加入 `PRUNED_20261208.md` |
| 明细 | [`PRUNED_20261208.md`](PRUNED_20261208.md) |

> 只删文件而不改历史**不会**让库体积变小：旧提交仍引用着这些文件。
> 被删的 1,283 个文件在本地权威库里都有 SHA-256 相同的副本；
> 清理前的完整历史保留在本地克隆里，可强推回滚。

## 7. 2026-12-08 本机路径脱敏（历史重写 + 强推）

| 项 | 值 |
|---|---|
| 触发 | 仓库可见性为 Public（此前文档记为 Private），本机绝对路径可被任意读取 |
| 范围 | `main` 可达的 9,897 个 blob：命中 **357 个 blob / 358 个文件**，替换 **2,655 处** |
| 方式 | 字节级替换成占位符（`<WORKTREE>` `<STAGE>` `<USER>` `<LIBRARY>` `<PRIOR_ROOT>` `<MATLAB>` `<TMP>` `<ROLLBACK_CLONE>`），经 `git filter-branch --index-filter` 重写全部 23 个提交，再 `--force-with-lease` 强推 |
| 核验 | 358 个差异文件逐个复核"旧内容按规则替换 == 新内容"，全部成立；复扫本机绝对路径 0 |
| 明细 | [`SECRET_SCAN_SUMMARY.md`](SECRET_SCAN_SUMMARY.md) §8 |

> 提交数不变（23）。重写前的 `main`（`76873d1`）保留在本地克隆的 `backup-pre-path-clean` 分支，可强推回滚。
