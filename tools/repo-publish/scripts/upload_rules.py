"""Shared classification rules for publishing a curated research library.

The principle is ALLOWLIST-FIRST: a file is uploaded because it matches an
allow rule, not because it survived a deny rule.  Everything not explicitly
allowed is excluded, so a new directory that appears in the working tree is
excluded by default until someone writes it into the allow rules.

Every decision carries a reason string, because "why is this in the repo"
has to be answerable for every single file.
"""

from __future__ import annotations

import os
from pathlib import Path

# ---------------------------------------------------------------- limits ---
MAX_FILE_BYTES = 5 * 1024 * 1024      # per-file ceiling for plain Git
GITHUB_HARD_LIMIT = 100 * 1024 * 1024  # GitHub refuses anything larger
LFS_CANDIDATE_MIN = 2 * 1024 * 1024    # files this big are reported for an LFS decision

# ---------------------------------------------------------- deny: dirs ---
DENY_DIRS = {
    "项目迁移": "冻结生产件 current_program_r2 与 176 个历史轮次，约 76 GB",
    "90_archive": "被取代的版本归档区",
    "99_quarantine": "待确认删除区",
    ".btsgm_venv": "Python 虚拟环境（含绝对路径与第三方包）",
    ".agents": "Agent 工具配置",
    ".claude": "本地 Agent 配置与个人 Skill（project-layout 另作精选复制）",
    "03_data": "数据主体目录，内容为空且属原始数据范畴",
}
# a directory whose NAME contains one of these is a working area
DENY_DIR_NAME_PARTS = ("scratch", "cache", "tmp", "temp", "debug",
                       "__pycache__", "_work", "workdir")
# directories whose name matches exactly are extraction/template work areas
DENY_DIR_NAMES_EXACT = {"ppx", "docx_x", "txt", "render_def", "render_tpl", "_bak"}

# ------------------------------------------------------- deny: suffixes ---
DENY_EXTS = {
    ".pyc": "编译缓存",
    ".log": "运行日志",
    ".fig": "MATLAB 图形私有格式（二进制、不可复现）",
    ".mat": "MATLAB 数据（默认全量排除，另行评估 LFS 或外部存储）",
    ".zip": "打包副本（与展开内容重复）",
    ".p12": "证书/密钥",
    ".pem": "证书/密钥",
    ".key": "密钥",
    ".crt": "证书",
    ".cer": "证书",
    ".pfx": "证书/密钥",
    ".jks": "密钥库",
    ".keystore": "密钥库",
    ".bak": "备份副本（与现行版本重复）",
}
# name fragments that make a file a credential candidate (case-insensitive)
DENY_NAME_PARTS = ("credential", "secret", "password", "passwd", "token",
                   "apikey", "api_key", "access_key", "private_key")

# -------------------------------------------------- deny: third party -----
THIRD_PARTY_DIR_PARTS = ("standards", "standard", "refs", "reference_algorithms")

# -------------------------------------------------------- allow: dirs -----
# top-level directories whose contents may be published, and what may come
# out of them
ALLOW_DIRS = {
    "00_research": "研究档案（唯一事实源）",
    "01_algorithms": "算法包与版本",
    "02_channels": "信道模型族",
    "04_experiments": "未登记轮次",
    "05_results": "对外结果",
    "06_references": "文献与标准（仅自撰笔记与引用信息）",
    "07_documents": "项目文档",
    "08_tools": "项目运维脚本",
    "SHARED_LITERATURE": "共享文献库：仅自撰笔记与引用元数据（第三方原文与抽取文本不上传）",
}

# 共享文献库里允许外发的子目录——**只有自撰笔记与元数据**。
# 01_论文原文（第三方 PDF）与 07_抽取文本_辅助（第三方抽取文本）不在表内，
# 一律按 third_party 拒绝；备份目录 _bak 由 DENY_DIR_NAMES_EXACT 拦下。
SHARED_LIT_ALLOWED = {
    "00_中文整理台账": "台账与索引（自撰）",
    "02_逐篇精读笔记": "逐篇精读笔记（自撰）",
    "03_横向综合": "横向综合与相关工作地图（自撰）",
    "04_项目启发与映射": "对本课题的启发与映射（自撰）",
    "05_项目实测分析": "基于实测的分析（自撰）",
    "06_文献元数据": "引用元数据（作者/标题/DOI/年份等引用信息）",
    "08_逐篇深读与落地规划": "逐篇深读与落地规划（自撰）",
}

# inside these, sub-trees that are run output rather than research asset
DENY_SUBTREES = {
    "04_experiments": ("ckpt", "logs", "raw"),
    "02_channels": ("ckpt",),
    "05_results": ("ckpt", "raw"),
    "01_algorithms": ("ckpt",),
}

TEXTISH = {".md", ".txt", ".csv", ".json", ".yaml", ".yml", ".m", ".py",
           ".sh", ".ps1", ".r", ".toml", ".cfg", ".ini", ".tex", ".bib",
           ".svg", ".html"}


def is_reparse(p: Path) -> bool:
    try:
        return bool(getattr(p.lstat(), "st_file_attributes", 0) & 0x400)
    except OSError:
        return False


def classify(rel: str, size: int, root: Path):
    """Return (decision, category, reason).

    decision is one of: ALLOW, DENY, LFS_CANDIDATE, REVIEW
    """
    parts = rel.replace("\\", "/").split("/")
    name = parts[-1]
    ext = os.path.splitext(name)[1].lower()
    low = name.lower()

    # ---- top-level deny
    top = parts[0]
    if top in DENY_DIRS:
        return "DENY", "denied_dir", DENY_DIRS[top]

    # ---- name-fragment deny anywhere
    for frag in DENY_NAME_PARTS:
        if frag in low:
            return "DENY", "credential_name", "文件名含疑似凭据片段 '%s'（按默认拒绝处理）" % frag

    # ---- extension deny
    if ext in DENY_EXTS:
        return "DENY", "denied_ext", "扩展名 %s：%s" % (ext, DENY_EXTS[ext])

    # ---- working-area directories
    for d in parts[:-1]:
        dl = d.lower()
        if dl in DENY_DIR_NAMES_EXACT:
            return "DENY", "scratch_dir", "目录名 '%s' 属解包/模板渲染工作区" % d
        for frag in DENY_DIR_NAME_PARTS:
            if frag in dl:
                return "DENY", "scratch_dir", "目录名含 '%s'，属工作/缓存区" % frag

    # ---- top-level allow list
    if top not in ALLOW_DIRS:
        return "DENY", "not_allowlisted", "顶层不在允许清单内"

    # ---- third-party material
    if top == "06_references":
        if any(p.lower() in THIRD_PARTY_DIR_PARTS for p in parts[:-1]):
            return "DENY", "third_party", "第三方文献/标准原文，无再分发授权"
        if ext in (".pdf", ".docx", ".zip", ".txt") and "reading_notes" not in parts:
            return "DENY", "third_party", "第三方文献抽取文本，不可再分发"
        if ext not in TEXTISH:
            return "DENY", "third_party", "仅允许自撰笔记与引用信息"

    # ---- shared literature library: our own notes only
    if top == "SHARED_LITERATURE":
        if len(parts) > 2:
            # a subdirectory of the library: only the note directories count
            sub = parts[1]
            if sub not in SHARED_LIT_ALLOWED:
                return "DENY", "third_party", \
                    "共享文献库子目录 '%s'：第三方原文/抽取文本或备份区，无再分发授权" % sub
        if ext not in TEXTISH:
            return "DENY", "third_party", "共享文献库仅允许自撰笔记与引用信息"

    # ---- run-output subtrees inside allowed dirs
    for sub in DENY_SUBTREES.get(top, ()):
        if sub in [p.lower() for p in parts[:-1]]:
            return "DENY", "run_output", "运行产物子目录 '%s'" % sub

    # ---- size
    if size > GITHUB_HARD_LIMIT:
        return "DENY", "too_large", "超过 GitHub 100 MB 硬限制"
    if size > MAX_FILE_BYTES:
        return "LFS_CANDIDATE", "size", "%.1f MB，超过 %d MB 普通 Git 上限，需 LFS 或外部存储决策" % (
            size / 1e6, MAX_FILE_BYTES // (1024 * 1024))

    if ext == ".pdf":
        return "DENY", "third_party", "PDF 默认不外发（版权未确认）"

    return "ALLOW", ALLOW_DIRS[top], "位于允许清单目录 %s" % top


def category_of(rel: str) -> str:
    parts = rel.replace("\\", "/").split("/")
    return parts[0] if len(parts) > 1 else "(root)"
