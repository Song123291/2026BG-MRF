# BGMRF_ALGO_PACKAGE_20261113 —— 冻结子算法 + 修复版 PC-SBL / HB-VBI / BG+MRF 可移植包

本包把 BG+MRF 工程里的两类算法源码**逐字节**提取出来，供下一个项目直接使用：

| 类别 | 内容 | 来源 |
|---|---|---|
| **冻结子算法** | `current_program_r2/` 整个目录（6 个臂 + 公共件 + 配置 + 入口 + 守卫 + 测试） | `<WORKTREE>\项目迁移\current_program_r2` |
| **修改版 PC-SBL** | `modified/v3_pc_*.m`（UAMP E 步 + **精确 MAP M 步**，b = 0.01） | `项目迁移\experiments\CONTINUOUS_REPAIR_V3_20261110\src` |
| **修改版 HB-VBI** | `modified/v3_hb_*.m`（`closed_joint_bc` 变体：GIG 矩 + 模型自身联合条件极大） | 同上 |

冻结副本与权威生产副本**逐字节相同**（SHA256 见 `MANIFEST_SHA256.csv`，可用 `verify_package` 复核）。
修改版是 2026-11-11 六臂修复版重跑轮（`TDLC_SIX_ARM_REPAIRED_RERUN_20261111`）**实际跑出结果**的那两臂。

---

## 1. 目录结构

```
BGMRF_ALGO_PACKAGE_20261113/
├── README.md                  本文件
├── MANIFEST_SHA256.csv        每个文件的 SHA256（相对包根）+ 来源路径
├── setup_package.m            加路径 + which(-all) 解析隔离自检
├── verify_package.m           按清单重算 SHA256（完整性门）
├── tools/make_manifest.m      重建 MANIFEST_SHA256.csv（改了包内文件后重跑）
├── api/                       统一调用层（本包新增的唯一"新代码"）
│   ├── algo_arms.m            臂登记表（唯一事实源）
│   ├── algo_run.m             统一调度器（同一契约）
│   ├── algo_nmse.m            NMSE 评分
│   └── selftest_demo.m        自包含自检（不需要任何外部数据）
├── current_program_r2/        ★ 冻结生产副本（逐字节）
│   ├── algorithms/{bgmrf, gmd_gamp_sbl, gmd_prior_uamp,
│   │               pc_prior_uamp, hb_prior_uamp, nig_prior_uamp}/
│   ├── common/  config/  assets/  main/  guards/  tests/  docs/
│   └── setup_current_program.m
├── modified/                  ★ 修复版 PC-SBL / HB-VBI / BG+MRF（逐字节）
│   ├── v3_pc_arm.m  v3_pc_model.m  v3_pc_mstep.m  v3_pc_grad_res.m
│   └── v3_hb_arm.m  v3_hb_model.m  v3_hb_joint.m  v3_hb_gig.m
├── results/CODE_RUNTIME_R2/   冻结入口 r2_entry 用的三份契约 CSV
└── docs/
    ├── ARM_TABLE.md           逐臂参数 / 来源 / 身份串
    ├── PROVENANCE.md          每个文件从哪来、sha256、依赖闭包
    └── RESULTS_REFERENCE.md   参考结果与其口径（引用必须带口径）
```

---

## 2. 快速开始

```bash
# 1) 只加本包（**不加**原工程目录），并打印解析自检
matlab -batch "restoredefaultpath; cd('.../BGMRF_ALGO_PACKAGE_20261113'); setup_package;"

# 2) 跑自包含自检（合成信道，不读任何外部文件）
matlab -batch "restoredefaultpath; cd('.../BGMRF_ALGO_PACKAGE_20261113'); setup_package; selftest_demo;"

# 3) 校验包内每个文件的 SHA256
matlab -batch "restoredefaultpath; cd('.../BGMRF_ALGO_PACKAGE_20261113'); verify_package;"

# 4) （可选）改了包内文件后，重建清单
matlab -batch "restoredefaultpath; cd('.../BGMRF_ALGO_PACKAGE_20261113'); setup_package; make_manifest;"
```

`setup_package` 会把**原工程目录从路径上排除**，并对每个关键符号打印 `which(-all)`；
若解析到包外，**直接报错**（不会静默用错副本）。另外出现 `shadowed copy` 行只作提示，不算错误。

---

## 3. 调用契约（所有臂一致）

```matlab
out = algo_run(arm_key, Y, A, sigma2);            % Y: P×L, A: P×Q, sigma2: 噪声方差
out = algo_run(arm_key, Y, A, sigma2, overrides);  % overrides: struct, 覆盖登记参数
db  = algo_nmse(h_true, out.h_hat);                % 10log10(||h-ĥ||²/||h||²)
```

`out` 的统一字段：`h_hat / iters / stop_reason / cost / identity / status / error_id / error_msg / cfg / raw`。
**某个臂抛错不会中断调用者**：错误被记进 `status='error'` 与 `error_id`，由调用方决定怎么处理。

臂登记表：

```matlab
arms = algo_arms();  % .key .display .family('frozen'|'modified') .impl .cfg .source .note
```

| key | 显示名 | 家族 | 实现 | 网格 |
|---|---|---|---|---|
| `BG_MRF` | BG+MRF | frozen | `fun2_bgmrf_uamp_v2` | Q≥102（E4 锁 102 节点图） |
| `GMD_GAMP_SBL` | GMD-GAMP-SBL | frozen | `fun1_gmd_gamp_sbl_v2` | 任意 |
| `UAMP_PCPRIOR` | PC-SBL（冻结对照） | frozen | `fun3_pcprior_uamp_v2` | Q=102 |
| `UAMP_HBPRIOR` | HB-VBI（冻结对照） | frozen | `fun4_hbprior_uamp_v2` | Q=102 |
| `UAMP_NIGPRIOR` | E-SBL | frozen | `fun5_nigprior_uamp_v2` | 任意 |
| `BGMRF_ANISO` | BG+MRF 各向异性 | frozen | `fun6_anisotropic_bgmrf_uamp_v1` | Q=102 |
| `PC_SBL_MOD` | PC-SBL（修复版 V3） | modified | `v3_pc_arm` | Q=840（nD=40） |
| `HB_VBI_MOD` | HB-VBI（修复版 V3） | modified | `v3_hb_arm` | Q=840（nL=40） |

**两套网格必须分清**：冻结族的 BG+MRF 读 `assets/fig2_v5492_strict_config.mat` 里的 181 条边（102 节点图），
所以它只能在 **Q≥102** 上跑；修复版 PC/HB 登记在 **Q=840**（nD=40 / nL=40）。自检脚本对两族分别用两套几何。

---

## 4. 修复版到底改了什么（不要当成"更好的算法"）

**PC-SBL（`v3_pc_arm`，`mstep='exact'`）**
- E 步仍是 **UAMP 近似**（`estep='uamp'`），**不是**精确后验；
- M 步换成**声明的完整数据目标 Q_c 上的精确 MAP M 步**（`v3_pc_mstep`）；
- 相对冻结版的关键差异是 **b = 0.01**（冻结版也是 0.01，但 nD=6→40）、以及 M 步形式；
- **已知行为：高 SNR 端退化成约 −11 dB 的平台**（20261111 轮实测，详见 `docs/RESULTS_REFERENCE.md`）。这是真实结果，原样保留。

**HB-VBI（`v3_hb_arm`，`variant='closed_joint_bc'`）**
- 用 **GIG 的矩**（`E[gamma]`、`E[1/gamma]`——**不是** `1/E[gamma]`）代替冻结版的点值；
- alpha 更新用**模型自身的联合条件极大**（`v3_hb_joint('map')`），并把 gamma 条件分布的 b 换成**完整数据**的 `S_l + 2T_l`；
- **注意**：这些是**模型变体**，不是"同一个算法的更快版本"。`v3_hb_arm` 内还有 `frozen_plug` /
  `gig_moment` / `closed_joint` / `gig_moment_wronginv`（**故意错的负对照**）四个基名加若干标志位，
  每个变体有**各自的身份串**，改 `variant` 就是**换算法**，不是换参数。
- **已知行为**：修复版相对原图那一支好 4.87…24.78 dB；但与 E-SBL / BG 的曲线交叉点在 15→20 dB，**保留交叉、不作单调化**。

---

## 5. 本包**不**包含的东西（避免误用）

- **不含** 20261111 轮用的 **闭环修复版 BG+MRF**（`mcl_arm` / `MRF_CLOSED_LOOP_REPAIR_20261111`）。
  本包里的 BG+MRF 是**冻结生产版**（`fun2_bgmrf_uamp_v2`），两者**不是同一个实现**，性能不可直接比较。
- **不含** 20261111 轮的**独立 BG**（`tud_solve`，UAMP-BG-EMV）与实验脚手架（`tsr_*`）、信道生成器、观测生成器。
- **不含** 任何结果数据（`results/` 下只有契约 CSV 与自检输出）。
- 冻结入口 `r2_entry.m` **可用**（契约 CSV 已随包放在 `results/CODE_RUNTIME_R2/`），但它跑的是**冻结五臂程序**，
  与修复版 PC/HB 无关；跑它会**在包根内**写 `results/CURRENT_PROGRAM_R2/`（该目录不在 SHA 清单里，属运行产物）。

---

## 6. 冻结件的**已知缺陷**（按原值保留，**未修**）

冻结包自带一份登记缺陷表：`current_program_r2/docs/KNOWN_ISSUES.md`（来源
`results/CODE_AUDIT_R1/DEFECT_REVIEW_MASTER.csv`，41 条终判：VERIFIED_PASS 40 / DEFECT_CONFIRMED 1）。
本包的施工纪律是**只登记不修**——公式、初始化、超参、迭代预算、停止条件、断言语义**一律保持原值**。

**下面这几条直接影响"把本包当库用"**：

| 编号 | 严重度 | 位置 | 对使用者的影响 |
|---|---|---|---|
| **A1 D-07 / A4 D-A4-03** | LOW | `algorithms/bgmrf/uamp_bgmrf_eq13_bg_ctrl567_local.m`（多处两参断言） | 断言**只给 msgID 不给消息文本** ⇒ 触发时抛 `MATLAB:error:missingMessageArgument`，**原 ID 丢失**。⇒ 用 `algo_run` 跑 BG+MRF 时，若 `out.error_id` 是 `MATLAB:error:missingMessageArgument`，**真实断言 ID 已经丢了**（去看 `out.error_msg` 定位）。 |
| **A3 D-10** | LOW | `common/uamp_likelihood_paper_local.m:86,123` | 行向量 `R` 能通过 `numel(R)==P` 检查；L123 的 `all()` 遇非标量抛通用错误。**生产路径 `R=U'*ybar` 恒为列向量，不可达**——但若你自造 `R` 或改写调用链会踩到。 |
| **A4 D-A4-01** | MEDIUM | `uamp_bgmrf_etastar_exactlike_local.m` | **该文件不在本包**（COPY_MAP 已排除）⇒ 它的"静默非有限输出"路径**没有被带进来**。若下个项目要引入该文件，**须先修**。 |
| **A3 D-06** | LOW（文档勘误） | `algorithms/*/fun1..fun5_*.m` 头注第 2 行 | 头注写 `*_UAMP_V1`，而文件/契约是 `*_v2.m`。**别被头注误导版本号。** |
| **A1 D-01** | MEDIUM | `main/main_v599_uamp5_v2.m:19-25` | 入口原先只断言 flag/protocol 存在性、**无源码 SHA 复算门**；本版由 `r2_preflight` P2（SHA 全量对照 + `.m` 覆盖完整性门）**实质解决**——改的是守卫层，**不是**对原 main 断言的改写。 |

完整表见 `current_program_r2/docs/KNOWN_ISSUES.md`。

---

## 7. 打包时的实测状态（2026-11-13）

- **解析隔离自检：28/28** 关键符号解析在包内，0 个 shadowed copy。
- **自包含自检：8/8 臂全部 `ok`，0 失败**（合成信道，两套几何）。
- **SHA256 清单：61 个文件，61 PASS / 0 FAIL / 0 MISSING**。
- **可移植性**：把 zip 解压到**本工程之外**的临时目录后重跑上述三项，**结果完全相同**——
  8 个臂的 NMSE **逐项数值一致**（同一随机种子 ⇒ 确定性可复现）。

> 这些只证明**代码可跑、文件未被改动**；**不证明**算法收敛或结果正确。

---

## 8. 引用纪律（从原工程继承）

- 报任何一个 NMSE 数字，**必须同时给出**：算法身份串、参数集、噪声是否已知、预算（轮数）、网格口径（Q 与两套网格换算）。
- 区间是 **95% 配对区间**，**跨零就是"不显著"**，不得只报点估计。
- 固定轮数**不代表**计算量相同（本工程实测 BG+MRF 与 BG 相差约 365 倍）。
- `verify_package` 通过**只说明文件没被改过**，**不说明算法收敛**。

