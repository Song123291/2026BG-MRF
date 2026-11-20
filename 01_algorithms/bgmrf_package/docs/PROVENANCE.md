# 出处与完整性（PROVENANCE）

## 1. 提取链

```
<WORKTREE>\项目迁移\current_program_r2          (权威生产副本, 39 个文件)
        │  逐字节复制
        ▼
BGMRF_ALGO_PACKAGE_20261113\current_program_r2\
        │
        ├── results\CODE_RUNTIME_R2\runtime_contract{,_r2sha,_gmdgamp_v1}.csv
        │       ← 从 项目迁移\results\CODE_RUNTIME_R2\ 复制（r2_entry 的预检门要读）
        │
<WORKTREE>\项目迁移\experiments\CONTINUOUS_REPAIR_V3_20261110\src
        │  逐字节复制 v3_pc_*.m / v3_hb_*.m
        ▼
BGMRF_ALGO_PACKAGE_20261113\modified\
```

**没有任何一行算法源码被改写。** 包内新增的代码只有 `api/`（4 个文件）、`setup_package.m`、
`verify_package.m` 和文档。

## 2. 权威副本的判定依据

生产权威副本是 `current_program_r2`，**不是** `current_program`、不是 `docs/` 下的注释版、
不是任何 `BACKUP*` / `pkgclone*` 快照。判定依据是
`项目迁移\results\CHANNEL_BUDGET_FORMAL_20261013\manifest_sha256.csv` 中
`role=production_read` 的 26 行（全部指向 `current_program_r2\` 且带 SHA256）。
**按文件名猜副本是本工程最大的历史风险**：`uamp5_config_v1.m` 有 20 份同名副本、
`fun2_bgmrf_uamp_v2.m` 有 29 份、`uamp_bgmrf_eq13_bg_ctrl567_local.m` 有 28 份，
挑错**不会报任何错**，只会让整个实验建立在错误代码上。

## 3. 交叉核对（本次打包实测）

本包内**修复版** 8 个文件的 SHA256，与 20261111 六臂重跑轮登记的
`protocol/algorithm_identity.csv`、`protocol/source_sha256.csv` **逐项一致**：

| 文件 | 本包实测 SHA256 | 与 20261111 轮登记 |
|---|---|---|
| `modified/v3_pc_arm.m` | `895508aba148415433a5f401a2570b8c844c809f87a4a6b4da607f5035cfbd73` | ✅ 一致 |
| `modified/v3_pc_model.m` | `721d84c6d4a7c0808d908b7267248e3acbfe136d0836f8b37a287708b1a6228e` | ✅ 一致 |
| `modified/v3_pc_mstep.m` | `f3eb20a2bfca8321b6de2d520bf3dc99bd4afbfc4d576dab190216926f3f3862` | ✅ 一致 |
| `modified/v3_pc_grad_res.m` | `eccec1d2e19a8770a83c2eaf79d226abad50d00372498abf6319a4acc0322c74` | ✅ 一致 |
| `modified/v3_hb_arm.m` | `feb3ff310505b2ccc322e6b42d345c23426d18674249adf6a49d4d2eed897fcb` | ✅ 一致 |
| `modified/v3_hb_model.m` | `85e282e37185966a415ed7ad0cbb7a973cde9de4c3591126111b2cd57b71070e` | ✅ 一致 |
| `modified/v3_hb_joint.m` | `cf5010896f7763e5890b3a274cba6ffbda2b868c4e9fb343164376562f6291df` | ✅ 一致 |
| `modified/v3_hb_gig.m` | `884cc2b03324efe5ffb02220215f01d576bc4b2fb203beee486372763250d86a` | ✅ 一致 |

冻结族中 `fun1_gmd_gamp_sbl_v2.m`、`fun5_nigprior_uamp_v2.m`、`uamp_likelihood_paper_local.m`、
`uamp5_config_v1.m` 也与该轮登记**逐项一致**。

⇒ **本包里的代码，就是 20261111 轮实际跑出那张六臂表的那份代码。**

## 4. 依赖闭包（实测：调用点扫描）

扫描方式：对每个 `.m` 提取 `标识符(` 形式的调用，剔除 MATLAB 内建，逐一确认是
**同文件局部子函数**、**包内其它文件**，还是**包外依赖**。

| 臂 | 包外依赖 | 结论 |
|---|---|---|
| 全部冻结臂 | **无**（`bp_core_field_local`、`fa_*`、`tud_*` 全是局部子函数） | ✅ 自洽 |
| 修复版 PC/HB | 仅 `uamp_likelihood_paper_local`（在 `current_program_r2/common/`） | ✅ 自洽 |

`fun2_bgmrf_uamp_v2` 依赖 `assets/fig2_v5492_strict_config.mat` 的 **E4**（181×2），
**路径是相对的**（`'..','..','assets'`）⇒ 包内必须保持
`current_program_r2/algorithms/bgmrf/` 与 `current_program_r2/assets/` 的相对层级。
**本包保持了该层级，勿改。**

## 5. 运行时唯一性

`setup_package.m` 用 `which(-all)` 对 28 个关键符号逐一检查**生效解析**（第一个命中）
是否落在包内；不落在包内**直接报错**。其它命中以 `shadowed copy` 提示（不算错，但可见）。

> 为什么要这么严：本工程的 `.m` 在工程树里有 20–29 份同名副本，
> MATLAB 的 `which` 一旦解析到 `docs/` 注释版或 `BACKUP` 快照，**不会有任何报错**。

## 6. 完整性门

`MANIFEST_SHA256.csv` 列出包内**每个**文件的 SHA256（相对包根）。
`verify_package` 重算并给出 PASS / FAIL / MISSING，任一失败即报错。

> ⚠ `verify_package` 通过**只说明文件没被改过**。
> 它**不说明**算法收敛、**不说明**参数合理、**不说明**结果正确。

## 7. 本包的已知缺口（故意不包含）

| 缺什么 | 为什么 | 影响 |
|---|---|---|
| 闭环修复版 BG+MRF（`mcl_arm`） | 它既不是"冻结子算法"，也不是本次指定的两个修改版 | 包内 BG+MRF 是**冻结生产版**，与 20261111 表里的 MRF 列**不是同一个实现** |
| 独立 BG（`tud_solve`，UAMP-BG-EMV） | 属实验脚手架 | 20261111 表的 BG 列无法用本包复现 |
| `tsr_*` 试验脚手架、信道/观测生成器 | 依赖原工程的 `observations/` 与信道数据 | 本包只能做**合成自检**，不能复现原表 |
| 结果数据 | — | 本包不含任何 NMSE 结果文件 |

⇒ **本包能复现的是"代码"，不是"那张表"。** 要复现那张表，需要原工程的数据与脚手架。
