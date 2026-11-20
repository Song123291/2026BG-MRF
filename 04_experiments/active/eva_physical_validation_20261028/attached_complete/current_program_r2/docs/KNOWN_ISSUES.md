# KNOWN_ISSUES — 本包相关已登记问题（未修、按原值保留）

> **GAMP 改版增补（2026-10-09）**：下表描述改版前的状态。臂 1 换引擎后：
> - `main/main_v599_uamp5_v2.m:19-25` 的 **A1 D-01（MEDIUM，入口无源码 SHA 复算门）已在本版由
>   `r2_preflight` P2 实质解决**（SHA 全量对照 + 本版新增的 `.m` 覆盖完整性门）。
>   该修复作用于**入口守卫层**，不是对原 main 文件断言的改写。
> - 新增条目 **G3-01（LOW，本版自登记）**：`persample_v2.csv` 中臂 2-5 的
>   `cost_prep_s` 记为 `NaN`（未单独埋点分解耗时，非 0）。理由：臂 2-5 为单一
>   求解循环，本轮指令只要求臂 1 的分解/迭代耗时分开记录，且不得改动其余四臂
>   的公式与调用。修复须写新版本。
> - 其余条目状态不变。

来源：`results/CODE_AUDIT_R1/DEFECT_REVIEW_MASTER.csv`（41 条终判，VERIFIED_PASS 40 / DEFECT_CONFIRMED 1）。
本包施工纪律：**只登记不修**——公式/初始化/超参/迭代预算/停止条件/断言语义一律保持原值（ADAPTATION_NOTES §2）。
下列条目均与本包 16 件中的文件有关，全部**未修复**；修复须按审计指令写新版本、不覆盖旧件。

| 编号 | 严重度 | 位置（本包文件:行） | 摘要 | 本包状态 |
|---|---|---|---|---|
| A1 D-01 | MEDIUM | `main/main_v599_uamp5_v2.m:19-25`（原 L9-15） | 入口只断言 flag/protocol 存在性，无源码 SHA 复算门；冻结后代码漂移入口不可检 | **未修**；仅执行 A-04 允许的加载路径迁移，断言内容逐字未动 |
| A1 D-07 | LOW | `algorithms/bgmrf/uamp_bgmrf_eq13_bg_ctrl567_local.m` L51-54, L57, L98, L107, L111, L114（模块内多处） | **两参断言 ID 退化**：仅给 msgID 不给消息文本，触发时抛 `MATLAB:error:missingMessageArgument`，原 ID 丢失（fail-fast 保留、诊断信息丢失） | **未修、按原值保留**（属断言语义，禁止改动） |
| A4 D-A4-03 | LOW（DEFECT_CONFIRMED，唯一升级项） | 同上 L57（`UBS13:LOGIT_DIM`）等 | 上条的实证：G4-5d 触发 L57 两参断言 → ID 未出现；审计登记修复清单含 L57 及 EXL L29/30/34（EXL 文件不在本包） | **未修、按原值保留** |
| A3 D-10 | LOW | `common/uamp_likelihood_paper_local.m:86,123` | 行向量 R 可通过 `numel(R)==P` 检查（消息却称 P×1）；L123 `all(isfinite(q_hat))&&...` 遇非标量 all() 抛通用 `MATLAB:nonLogicalConditional`。生产路径 R=U'*ybar 恒为列向量，不可达 | **未修、按原值保留**（输入校验类；生产链不可达） |
| A4 D-A4-01 | MEDIUM | `uamp_bgmrf_etastar_exactlike_local.m:55-81`（**该文件不在本包**） | EXL 对 ybar/prior 的 NaN/Inf 无门、无复位，stop_reason 伪装正常——唯一静默非有限输出路径 | **登记备查**：文件未复制入包（COPY_MAP 已排除）；若未来纳入须先修 |
| A1 D-06 | MEDIUM | 原 main L34/71/79/80 | 历史 main 固定路径覆写无 exists-then-abort | **本包已按 A-03/§1 缓解**：输出改 `results/CURRENT_PROGRAM/<runID>/` + `U5V2:REFUSE_OVERWRITE` 拒写门（输出目录适配，非算法改动）；原文件仍为原值 |
| A3 D-06 | LOW（DOC_LABEL） | `algorithms/*/fun1..fun5_*.m` 头注第 2 行 | 头注写 `*_UAMP_V1` 而文件/契约是 `*_v2.m`（已知文档勘误 DOC_ERRATA_V2R4） | **未修、按原值保留**（注释即断言身份的一部分，禁改） |
| A1 D-10 | MEDIUM | `experiments/V602_BGMRF/v602_dev_run.m`（**不在本包**） | v602 系列入口无 flag/protocol/种子守卫 | **登记备查**：v602 文件不入本包；本包入口守卫完整保留（main L19-25 + 拒写门） |

其他不入本包但同源的登记项（v601/v602/根 BP/EXL/统计夹具类）见 `results/CODE_AUDIT_R1/DEFECT_REVIEW_MASTER.csv` 全表与 `FINAL_REPORT_ZH.md` §四。

**结论口径**：本包是"逐字节复制 + 三类路径适配"的结构迁移件；上述问题**均未修、按原值保留**，数值行为应与历史链 U 一致（回归验证属 Agent C 范围）。
