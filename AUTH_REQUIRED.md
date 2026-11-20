# AUTH_REQUIRED — 推送所需的授权

> 暂存区已就绪并通过全部本地校验；**只差认证**。
> 本机当前**没有** `gh` CLI、没有 git credential helper、没有 GitHub SSH 私钥，
> 因此**无法自行完成 push**。以下三条路径任选其一。

## 现状核实（2026-11-20）

| 项 | 结论 | 证据 |
|---|---|---|
| 账号 `Song123291` | **存在** | `GET https://github.com/Song123291` → 200，标题 "Song123291 · GitHub" |
| 仓库 `Song123291/2026BG-MRF` | **存在**（私有、尚无提交） | `git ls-remote` → exit 0 / 空引用表；对照"必定不存在的仓库名" → exit 128 `Repository not found`。两者**行为不同**，故目标存在 |
| 网络到 GitHub 的 git smart-HTTP | **通** | 5/5 次 `git ls-remote https://github.com/git/git.git` 成功 |
| 本机 GitHub 凭据 | **无** | 无 `gh.exe`、无 `git-credential-manager`、Windows 凭据管理器无 GitHub 条目、无 GitHub SSH 私钥 |
| 仓库可见性 | 待推送后复查 | 匿名 HTML 404 + git 端点 401，与私有仓库一致 |

## 三条路径

### 路径 A（推荐）：`gh` CLI + `gh auth login`

需要你**交互式**执行（我无法代跑交互式登录）：

```powershell
winget install --id GitHub.cli
gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git
```

完成后告诉我，我执行：

```bash
bash <WORKTREE>/.upload-work/push_repo.sh
```

### 路径 B：Personal Access Token（你自己推）

```powershell
git -C <STAGE> push -u origin HEAD:main
```

在提示时输入你的用户名与 PAT（PAT 需 `repo` 权限）。
**不要**把 PAT 写进任何文件、脚本或命令历史。

### 路径 C：SSH

若你已有 GitHub SSH 密钥：

```powershell
git -C <STAGE> remote set-url origin git@github.com:Song123291/2026BG-MRF.git
bash <WORKTREE>/.upload-work/push_repo.sh
```

## 推送后必须完成的远端验证

1. 在**干净临时目录**克隆：`git clone https://github.com/Song123291/2026BG-MRF.git`
2. 比对 `UPLOAD_MANIFEST.csv`：文件数量与**逐文件 SHA-256**
   ```powershell
   python .claude\skills\repo-publish\scripts\verify_manifest.py --dir <克隆目录> --manifest <克隆目录>\UPLOAD_MANIFEST.csv
   ```
3. 复跑密钥扫描（`--mode secrets`）
4. 确认仓库**仍为 Private**
5. 记录：最终 commit SHA、文件数、总大小、排除目录、LFS 文件、验证结果

## 不要做的事

- ❌ 不要把 PAT 写进脚本、`.git/config`、日志或本文档；
- ❌ 不要在 `<WORKTREE>`（工作目录）里 `git init` —— 仓库只在暂存区；
- ❌ 不要擅自修改仓库可见性；
- ❌ 不要扩大 GitHub 应用对仓库的访问范围；
- ❌ 不要在扫描未通过前 push。
