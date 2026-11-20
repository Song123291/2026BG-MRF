# SECRET_SCAN_SUMMARY — 敏感信息扫描结果

> 扫描对象：暂存区 `<STAGE>`（上传内容的唯一来源）
> 扫描时间：2026-11-20
> 扫描器：`.claude/skills/repo-publish/scripts/upload_scan.py --mode secrets`
> **本报告只记录数量与类别，不含任何样本内容。**

## 1. 结果

| 类别 | 命中 | 判定 |
|---|---:|---|
| 私钥/证书内容块（`BEGIN ... PRIVATE KEY` / `CERTIFICATE`） | **0** | 通过 |
| GitHub 令牌（`ghp_*` / `github_pat_*`） | **0** | 通过 |
| AWS 访问密钥（`AKIA*`） | **0** | 通过 |
| `api_key` / `password` / `secret` / `access_token` 赋值 | **0** | 通过 |
| `Authorization: Bearer/Basic` 头 | **0** | 通过 |
| 邮箱地址（PII） | **0** | 通过 |
| SSH 身份写法（`git@github.com`） | 1 | 非 PII，是本仓库自己的远端地址 |
| **本机绝对路径** | 11 | 见 §3 —— 已判定为可接受，但**公开化前必须处理** |

**凭据类文件名复查**（`*.p12` `*.pem` `*.key` `*.crt` `*.cer` `*.pfx` `.env*`
`*credential*` `*secret*` `*password*` `*token*`）：暂存区**零命中**
（唯一匹配项是本扫描器自身的 `_work/secrets_findings.csv`，已被 `.gitignore` 排除）。

## 2. 原始工作目录里的敏感文件

工作目录中确实存在凭据类文件，**全部位于默认拒绝目录内**，从未进入暂存区：

| 文件 | 性质 | 所在目录 |
|---|---|---|
| `matlabPkey.p12` | MATLAB 首选项密钥 | `项目迁移/experiments/*/prefs/` |
| `thisMatlab.pem` | MATLAB 本地许可校验证书 | `项目迁移/experiments/*/prefs/`、`99_quarantine/migration_trash_20261010/MathWorks/` |

这两类由 `项目迁移/` 与 `99_quarantine/` 的整目录拒绝规则挡下——这正是
allowlist-first 的价值：新增的 `prefs/` 目录不需要额外规则也不会漏进来。

> `SEED_TOKENS_*.txt` / `TOKENS_*.txt` **不是凭据**，是随机种子列表
> （部分脚本的输入证据集）。它们按名称规则被默认拒绝，属保守判定。

## 3. 11 处本机路径泄漏：逐条性质

| 文件 | 路径形态 | 性质 | 处置 |
|---|---|---|---|
| `08_tools/finalize_junction.ps1` 等 5 个 | `C:\Users\<user>\Desktop\2026BG+MRF` | **功能性**：脚本据此重建 C 盘目录联接，改写即失效 | 保留 |
| `00_research/layout/historical_contract_issues.csv` | `C:\Users\<user>\AppData\Local\Temp\cnr_verify\...` | **证据本身**：14 条历史临时证据缺失项的原始路径，改写即失真 | 保留 |
| `07_documents/开题报告/插图建议_20261019/make_figures.py`、`MATLAB直接导出_20261104/verify_exports.py` | `C:\Users\<user>\.codex\tmp\...` | 本地 scratch 依赖路径 | 保留 |
| `docs/LAYOUT.md`、`SECRET_SCAN_SUMMARY.md` | `C:\Users\...` | **本文档在描述这件事本身** | 保留 |

**判定理由**：三者都不是凭据；前两类是功能路径与证据路径，
按项目纪律"不改旧清单、不批量改源码路径"不得改写；
仓库为 **Private**，泄漏的是仓库所有者自己的用户名。

另 1 处 `git@github.com` 在 `AUTH_REQUIRED.md`，是本仓库自己的 SSH 远端写法，非 PII。

## 4. 硬性前置条件

> ⚠️ **若本仓库可见性由 Private 改为 Public，必须先做路径脱敏**：
> 重写 §3 中的 9 处路径并重新生成 `UPLOAD_MANIFEST.csv`，
> 重新跑密钥扫描，再推历史改写（因为路径已进入 Git 历史，仅改当前文件不够）。

## 5. 复现

```powershell
python .claude\skills\repo-publish\scripts\upload_scan.py --mode secrets `
    --dir <STAGE> --csv <STAGE>\_work\secrets_findings.csv
```

含样本的明细落在 `_work/`（已 `.gitignore`），仓库内只保留本报告。
