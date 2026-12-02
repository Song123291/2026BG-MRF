# E 侧本轮清理回执（2026-11-30）

> 授权：E 会话用户在本会话弹框中直接确认：① `run_all.m` 迁到 `tools/` 并改引用；
> ② tmp 冗余"再调查一遍，无引用、无用、非计算证据就删"。

## 1. 根级脚本真实迁移

- `run_all.m` → `tools/run_all.m`（文件系统真实移动，原路径已不存在）。
- **关键修正**：脚本第 22 行原用 `fileparts(mfilename('fullpath'))` 当项目根；迁移后会把 `tools/` 当根、所有 `05_data`/`06_results`/`07_figures` 路径错位。已改为 `fileparts(fileparts(mfilename('fullpath')))`，输出目录不变。
- 当前文档的引用已同步：`README.md`、`REPRODUCE.md`、`05_data/README.md`、`06_results/README.md`、`07_figures/README.md`（共 5 个）。
- **历史记录不改**：`CHANGELOG.md`、`DECISIONS.md`、`FILE_MOVEMENT_MAP.md`（仅加一条迁移备注）、共享总规划中的 `run_all.m` 均按"历史时点记录"保留旧路径。
- 台账：`E_ROOT_LEGACY_SCRIPT_INVENTORY_20261130.csv`（状态已改为 MOVED_TO_tools）。

## 2. tmp/ 重复文件调查（逐组，99 个冗余）

台账：`E_TMP_DUPLICATE_REPORT_20261130.csv`（17 组 / 99 冗余 / 4.2 MB）、
`E_TMP_DUP_INVESTIGATION_20261130.csv`（116 行逐文件判定：组保留件 + 99 冗余件）。

判定规则（用户原话）：**无引用、无用、非计算证据**才删。逐文件结果：

|类别|数量|处置|
|---|---|---|
|计算证据 / 日志 / 测试产物（`npz`、`audit`、`result`、`log`、`trace`、`snapshot`、`output`、`test`）|若干|**KEEP**|
|vendored 依赖树（`tmp/docx_vendor/**`：`onnxruntime` 模型、`numpy`/`pymupdf` 资源、`dist-info/WHEEL`、`LICENSE` 等）|绝大多数|**KEEP**（删除会破坏 vendored 包完整性，且不能证明无用）|
|项目外文本引用命中|0 额外|KEEP|
|**同时满足三条件**|**0**|**不删任何文件** ✓|

结论：这 99 个"冗余"虽然 SHA 相同，但全部属于**计算证据**或**vendored 依赖的合法重复文件**，按你的规则**一个都不删**。`tmp/` 本身 480M（含 `docx_vendor` 429M）保持不变。

## 3. 空目录

全项目（排除 `.git`）当前 **0 个空目录**（上一轮已清理 3 个）；本轮无新增删除。台账 `E_EMPTY_DIRECTORY_REGISTER_20261130.csv` 仍只有表头。

## 4. 校验

- 根目录文件现为 `README.md`、`REPRODUCE.md`（＋ `.gitattributes`、`.gitignore`），无遗留脚本。
- `tools/run_all.m` 存在，项目根推断已修正。
- 全树 Junction / 符号链接 / reparse point = **0**（扫描 `.git` 除外）。
- 共享库本轮未动：D/E 64 文件 diff 0、papers 11/11 同名同哈希（上轮实测，本轮无变化）。
- 旧名引用（台账外）0（上轮实测，本轮无变化）。
