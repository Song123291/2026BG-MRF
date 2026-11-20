# current_program_r2 — CODE_RUNTIME_R2 入口层包（唯一启动入口）

> **⚠ 本包已于 2026-10-09 进入 GAMP 改版（R3）：臂 1 由 UAMP 改为 GAMP。**
> 本文件下方的 v2 描述保留为改版前的历史事实记录；改版的改动清单、身份表、
> 计时口径与契约分层见 **`README_GMDGAMP_R3.md`**（改版的权威说明）。
> 唯一启动命令不变。

本目录 = `current_program/`（CODE_LAYOUT_R1 已验收 v1 包）的**逐字节复制**（22/22 SHA 相等，见 `results/CODE_RUNTIME_R2/R2_COPY_RESULT.csv`），其上**仅**叠加运行入口层（r2 入口、P1-P7 门、重放守卫、输出根切换）。算法公式、参数、初始化、预算、停止条件与 v1 **逐字节相同**（逐行改动清单见 `results/CODE_RUNTIME_R2/ENTRY_GUARD_SPEC.md`）。v1 原件全程只读未动。

## 唯一启动命令

```
cd <ROOT>
matlab -batch "restoredefaultpath; run('current_program_r2/main/r2_entry.m')"
```

- 指定 runID：`CURRENT_PROGRAM_RUNID=myrun matlab -batch "restoredefaultpath; run('current_program_r2/main/r2_entry.m')"`（或工作区变量 `run_id` / `r2_opts.run_id`）。
- `restoredefaultpath` 先清陈旧 pathdef；入口**不**静默清洗，任何残留污染由 P1 拒绝（fail-closed）。
- **先全部检查、全过后才生成数据**：`r2_entry.m` → `guards/r2_preflight.m` 依次执行 P1→P7，全 PASS 才 `run(main)`；任一失败= `U5R2:*` 报错 + `results/CODE_RUNTIME_R2/r2_entry_log.txt` 留痕 + 非零退出，绝不静默降级。

## 检查顺序（P1-P7，实现位置见 ENTRY_GUARD_SPEC.md）

1. **P1 路径实解析**：11 个链上符号 + 3 个 r2 符号 `which -all` 全部必须解析到本包内；路径表中位于项目根但不在本包内的条目 → 拒（`U5R2:P1_PATHLIST` / `U5R2:P1_RESOLVE`）。
2. **P2 SHA 全量对照**：活动源码+配置+固定资产逐件 SHA 对照冻结契约（v1 final SHA 体系+资产 SHA，入口层 3 件对照 ERRATUM 追加件）→ 不符拒（`U5R2:P2_SHA`）。
3. **P3 配置三方比对**：运行时 config vs 协议 `pr.cfg` vs 源码字面（config 17 字段 + fun2 bp 三参数 + main snrs/Tmax 字面）→ 不一致拒（`U5R2:P3_CFG`/`U5R2:P3_SOURCE`）。
4. **P4 runID+输出路径**：`^[A-Za-z0-9][A-Za-z0-9_\-]{0,63}$`、规范化后必须落在 `results/CURRENT_PROGRAM_R2/<runID>`、无 `..`/绝对路径逃逸、目录已存在拒写（`U5R2:P4_RUNID`/`P4_PATH`/`P4_EXISTS`）。
5. **P5 信道种子+噪声映射（数据生成前）**：全部在授权段 993001:993300、唯一、非 CONFIRM 段；噪声基=4290000000；nS=7；`noise_base+(c-1)*49+(s-1)*7` 全 2100 流逐个重算唯一、末值=4290014693、≤2^32−1；flag 登记文本在场（`U5R2:P5_*`）。
6. **P6 bootstrap 统计资源（rng 前）**：种子=982001、B=5000、输出目录属本轮（`U5R2:P6_BOOT`/`P6_OUTROOT`；stats 内同门 `U5R2:P6_BOOTSTAT`）。
7. **P7 完整格网索引**：Q=102=17×6、64×128 对应、窗口双射且在数值域内、E4 181 边真四邻域/无自环无重复/102 节点全覆盖（`U5R2:P7_GRID`/`P7_E4`）。

## 负例清单指针

`results/CODE_RUNTIME_R2/NEGATIVE_TESTS.md`（N1-N7，每例日志在同目录 `logs/`）。

## 与 v1 的差异（仅入口层）

| 文件 | 改动 | 类别 |
|---|---|---|
| `main/main_v599_uamp5_v2.m` | 输出根 1 行 `CURRENT_PROGRAM`→`CURRENT_PROGRAM_R2` | 路径/输出保护 |
| `common/stats_v2r1.m` | src 路径 1 行同上 + 插入 P6 守卫块（9 行，位于 protocol 载入后、rng 前） | 路径/资源检查 |
| `common/figs_fixednames_r1.m` | src/out 路径 2 行 + 数据来源注释 1 行同上 | 路径 |
| `main/r2_entry.m`（新） | 唯一启动入口 | 入口 |
| `guards/r2_preflight.m`（新） | P1-P7 门（零 rng） | 入口/资源检查 |
| `guards/r2_replay_guard.m`（新） | 历史重放授权白/黑名单（仅本包，不改共享文件） | 入口/资源检查 |
| `README_R2.md`（新） | 本文件 | 文档 |

其余 19 件与 v1 逐字节相同（16 件契约登记件中的 13 件 + setup/tests/docs/README_CURRENT）。改动逐行登记与 SHA（ERRATUM 追加件 `runtime_contract_r2sha.csv`）见 `ENTRY_GUARD_SPEC.md` 与 `CONTRACT_FREEZE.txt`。

## 算法身份（与 v1 相同，禁止混称）

五臂身份声明见 `README_CURRENT.md` 表格（臂1/3/4/5 = 先验适配**派生**、臂1 **未运行原 GAMP**、臂2 = 忠实包装）；本轮零算法改动，声明原样继承。图例/强制句按 V599 FIXEDNAMES R1 记录。

## 输出

- main：`results/CURRENT_PROGRAM_R2/<runID>/`（`formal_v2_log.txt`、`checkpoint_v2.mat`、`persample_v2.csv`、`estimates_v2.mat`）；目录已存在即拒写。
- stats/figs：同 run 目录下 `stats_v2r1/`、`figs_fixednames_r1/`（拒写门保留）。
- 不写任何历史结果目录；历史资源仅按「历史重放」授权使用（`guards/r2_replay_guard.m`）。
