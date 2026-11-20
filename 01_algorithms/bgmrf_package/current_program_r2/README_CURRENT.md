# current_program — 唯一推荐入口（CODE_LAYOUT_R1 / Agent B 建包）

本目录是五算法共同 UAMP 链（链 U）的**隔离新程序包**：16 件历史源码/资产逐字节复制 + 4 件仅路径适配（main / fun2 / stats_v2r1 / figs_fixednames_r1）。历史文件零修改。

## 算法身份声明（五算法身份，禁止混称）

本包五个臂全部运行在**同一统一 UAMP likelihood** 下，其中四条为**先验适配派生版，不是原独立算法的完整实现**：

| 包内文件 | 实际身份 | 不得标称为 |
|---|---|---|
| `fun1_gmdprior_uamp_v2.m` | UAMP-ΓSBL（GMD 先验适配派生；**未运行原 GAMP**） | 原 GMD-GAMP-SBL |
| `fun2_bgmrf_uamp_v2.m` | BG+MRF 忠实派生（经 `uamp_bgmrf_eq13_bg_ctrl567_local` 生产模块，内嵌 BP） | —（忠实派生，仍属统一 likelihood 语境） |
| `fun3_pcprior_uamp_v2.m` | UAMP-PCSBL（PC 先验适配派生） | 原 PC-SBL |
| `fun4_hbprior_uamp_v2.m` | UAMP-HBVBI（HB 先验适配派生） | 原 HB-VBI |
| `fun5_nigprior_uamp_v2.m` | UAMP-NIGSBL（NIG/E-SBL 先验适配派生） | 原 E-SBL |

- 历史独立四算法（`algorithms_release/`：GMD-GAMP-SBL、PC-SBL、HB-VBI、E-SBL）**不在本包内**，登记见 `results/CODE_LAYOUT_R1/HISTORY_INDEX.md`，与本包禁止混放混称。
- 配置身份：`uamp5_config_v1.m` 是链 U **唯一默认配置**；R2 `G0_K005` 为独立研究轮**开发候选**（不在本包、不替换默认、不称已确认最优）。
- 若基于本包出图，图例身份与强制句按 V599 FIXEDNAMES R1 记录执行。

## 唯一推荐入口

```
cd <ROOT>/current_program
matlab -batch "run('main/main_v599_uamp5_v2.m')"
```

- 从 `current_program/` 下用**全路径 `run()`** 启动（`run()` 会把 cwd 切到 main/，脚本内一切路径均基于 `mfilename('fullpath')` 推算，不依赖 pwd）。
- 运行 ID 规则（main 自动解析）：工作区变量 `run_id` 入参 > 环境变量 `CURRENT_PROGRAM_RUNID` > 默认 `UAMP5-CURRENT-<yyyymmdd_HHMMSS>`。
  - 指定 runID 示例：`CURRENT_PROGRAM_RUNID=myrun matlab -batch "run('main/main_v599_uamp5_v2.m')"`
- **目标目录已存在即报错拒写**（`U5V2:REFUSE_OVERWRITE`），不覆盖任何已有输出。

## 输出目录规则

- main：`<ROOT>/results/CURRENT_PROGRAM/<runID>/`（`formal_v2_log.txt`、`checkpoint_v2.mat`、`persample_v2.csv`、`estimates_v2.mat`）。
- stats（可选后处理）：写 `<runID>/stats_v2r1/`；需先给 `run_id`（工作区变量或环境变量），已有子目录即拒写。
- figs（可选后处理）：读 `<runID>/stats_v2r1/`，写 `<runID>/figs_fixednames_r1/`；同上拒写。
- **不写任何历史结果目录**；stats 的旧 stats_v2 CSV 对照读取默认关闭（`compare_old=false`，置 true 才从历史目录**只读**）。

## 包结构

```
current_program/
├── setup_current_program.m        # 显式 addpath 9 个包内目录 + which 自检（8 符号）
├── README_CURRENT.md              # 本文件
├── main/main_v599_uamp5_v2.m      # 入口（A-01..A-09 适配）
├── config/uamp5_config_v1.m
├── common/  case_builder_v1, cand_grid_local, uamp_likelihood_paper_local,
│            stats_v2r1(适配), figs_fixednames_r1(适配)
├── algorithms/
│   ├── gmd_prior_uamp/fun1_*.m
│   ├── bgmrf/     fun2_*(适配), uamp_bgmrf_eq13_bg_ctrl567_local.m
│   ├── pc_prior_uamp/fun3_*.m
│   ├── hb_prior_uamp/fun4_*.m
│   └── nig_prior_uamp/fun5_*.m
├── assets/    protocol_v2.mat, fig2_v5492_strict_config.mat   # SHA 与 COPY_MAP 一致
├── guards/    PREREG_FROZEN.flag
├── tests/     path_check.m, smoke_deterministic.m
└── docs/      DOC_POINTERS.md, KNOWN_ISSUES.md
```

## 路径隔离

- `setup_current_program.m` **只** addpath 上表 9 个包内目录；**不**递归、**不**加项目根、不加 experiments/_archive/docs/tmp/results。
- fun2 的 E4 资产用 mfilename 相对推算（`../../assets/fig2_v5492_strict_config.mat`），不依赖 setup 注入全局变量。
- 验收：`matlab -batch "run('current_program/tests/path_check.m')"` → 日志 `results/CODE_LAYOUT_R1/B_path_check_log.txt`，出现 experiments/_archive/docs/根目录即 FAIL。

## 测试（不含数值回归）

- `tests/path_check.m`：干净会话（restoredefaultpath + setup）下 8 关键符号 `which -all` 全部落在包内或 MATLAB 自带。
- `tests/smoke_deterministic.m`：零 rng 固定闭式单实例（Q=102），fun1/fun2 各 1 次迭代，仅断言有限输出+维度+迭代计数。数值回归归 Agent C。

## 来源 SHA 映射与已知问题（指针）

- 映射与逐字节复制证据：`results/CODE_LAYOUT_R1/COPY_MAP.csv`（orig_sha256）、`results/CODE_LAYOUT_R1/B_COPY_RESULT.csv`（16/16 match）。
- 4 件适配 diff：`results/CODE_LAYOUT_R1/B_ADAPTATION_DIFF.md`（bytecopy SHA → final SHA + 逐行决策）。
- 依赖清单/调用图/历史索引：见 `docs/DOC_POINTERS.md`（指针+SHA，不搬内容）。
- 已知未修问题（按原值保留）：`docs/KNOWN_ISSUES.md`。
- 构建记录与偏差：`results/CODE_LAYOUT_R1/B_BUILD_NOTES.md`。
