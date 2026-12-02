# 身份 · 验收 · 正式轮 —— 对应表与复现命令

轮次：`EXP-20261128-MD-EXP001-REPAIR`
本表把**四个东西**绑在一起：①**代码身份**（含配置、协议、种子、脚本）②**验收身份**（判决在哪个身份下做出）③**结果摘要** ④**运行 ID**。
**分开引用旧的验收结论是不允许的**（`round-protocol` 纪律一）。

---

## 1. 四个东西的对应

| # | 项 | 值 |
|---|---|---|
| ① | **代码身份（最终）** | `428b02cdad8300435eab8c425468f758cb8d47eb7bad18ebeb31595d5c15c305`（**60 个文件**） |
| | 身份配方 | `path:sha256` 逐行 → 排序 → 以换行连接（**无尾换行**）→ 再取 SHA-256 |
| | 配方校准 | 作用在旧轮的 35 个文件上**精确复现**其 `044f312c8aad26708dcf721741911b9ebb8ed26892b8470a02b5d70debadde46` ⇒ **配方正确** |
| | 分组身份 | `EST dcf9f629…` ／ `STAT 56a7095a…` ／ `XCHK a257135a…` ／ `PRES 218af9d6…` ／ `ORCH 545945af…` ／ `EVID 9e63f1cb…` |
| ② | **验收身份** | **与 ① 相同**（`checks_original.txt` / `checks_diagnostic.txt` / `checks.txt` 与 `evidence/checks_python.txt` 全部在 `428b02cd…` 下做出） |
| | 配置封 | `config_hash = 638caeeb8fc33125146fa0bb5e75c4c0e5474b180bf8ff9c1b475a454bbdf738`（**项目的规范算法** `ralib.snapshot_config_hash`，排除自身字段 ⇒ 封两次不变） |
| ③ | **结果摘要** | **85 项检查：82 PASS、3 FAIL、`all_pass = false`**；交付表中 **0 条失败行**；方向类 **8/8** 与预登记 `expect` 一致 |
| | 三条 FAIL | `E3-G1`（原判据在 ε=1e-2 档数学上不可达）、`E4-G2`（原始打分的绝对阈值不标度不变）、`R2-MEMORY`（**空 MATLAB 进程基线就超 300 MB**） |
| ④ | **运行 ID** | 见 `logs/run_all.log`；计算 **91.383 s** + 图件 **9.996 s**（**单核**，`actual_maxNumCompThreads = 1`） |

### **EST 组在正式执行前后未变 ⇒ 逐例结果与最终身份绑定**

正式执行是在 `c2961e69…` 的冻结下进行的（那一版 `EST` 组身份 = `dcf9f629…`），
**最终冻结 `428b02cd…` 的 `EST` 组身份仍是 `dcf9f629…`** ⇒ **产生逐例结果的那组代码没有变过**。
执行之后只动过 `tools/`（`XCHK` 组，判决与验证脚本），因此**判决在最终身份下重跑**，而**没有沿用任何旧判决**。

---

## 2. 身份的覆盖范围（与旧轮的差别）

| | 旧轮 `EXP-20261127-MD-EXP001` | 本轮 |
|---|---|---|
| `src/*.m` | ✔ | ✔ |
| `tests/*.m` | ✔ | ✔（5 个单元测试**逐字未改**） |
| **配置 `config_snapshot.yaml`** | ✘ | ✔ |
| **`parameters.csv`** | ✘ | ✔ |
| **验收协议（`ACCEPTANCE_ORIGINAL.md` / `ACCEPTANCE_PROPOSED_v1.md`）** | ✘ | ✔ |
| **种子清单 `protocol/SEEDS.csv`** | ✘ | ✔ |
| **来源清单 `VENDOR_SOURCES.csv` / `UPSTREAM_SHA256.csv`** | ✘ | ✔ |
| **执行/验收用的 Python 与 PowerShell 脚本** | ✘（`tools/` 全部不在身份内 ⇒ 改一个验收脚本不会撤销判决） | ✔ |
| 分组的正确性 | `md_e1..md_e4` 误归 `ORCH`（`affects = no`） | 四个驱动归 **`EST`** |

---

## 3. 复现命令（按顺序）

```bash
# 0. 环境：MATLAB R2023b（<MATLAB>\bin\matlab.exe）、Python 3.12 + numpy（.btsgm_venv）
cd <WORKTREE>/00_research/runs/EXP-20261128-MD-EXP001-REPAIR

# 1. 协议：原判据（逐字提取）+ 修订草案（PROPOSED）
python tools/r1_acceptance_original.py
python tools/r1_config_snapshot.py && python tools/md_seal_config_hash.py

# 2. 旧轮的只读保全与按原判据的复判
python tools/r0_upstream_hash.py build && python tools/r0_upstream_hash.py verify
python tools/r0_strict_verdict.py
python tools/r0_fit_inventory.py

# 3. 静态预检（MATLAB 自己的 linter + 本轮的结构检查）
matlab -batch "addpath('tools'); md_matlab_preflight"
python tools/md_matlab_syntax_check.py

# 4. 正式执行（单核 + 外部内存监测；先跑空进程基线，再跑本轮）
powershell -NoProfile -ExecutionPolicy Bypass -File tools/md_mem_monitor.ps1 \
  -MatlabExe "<MATLAB>\bin\matlab.exe" \
  -RoundRoot "<WORKTREE>\00_research\runs\EXP-20261128-MD-EXP001-REPAIR" -PollMs 500
python tools/r4_mem_summary.py

# 5. 判决（MATLAB）与独立第二实现（Python），再生成 claim 表
matlab -batch "addpath('src'); md_checks"
python tools/r1_checks_python.py
python tools/r5_claim_evidence.py

# 6. 变异测试（5 类扰动 + 1 个正控）
python tools/r4_mutation_test.py

# 7. 冻结与复核（**执行前**冻结，**执行后**只读复核）
matlab -batch "addpath('src'); md_identity(true)"
python tools/r1_freeze_identity.py
```

---

## 4. 执行后的只读复核（已做）

| 复核 | 结果 |
|---|---|
| 身份清单逐文件重算 | **60 个文件 0 失配**，身份 `428b02cd…` |
| 配方校准（用旧轮的已知答案） | **OK** |
| 配置封复现 | **OK**（`638caeeb…`） |
| **旧轮 `EXP-20261127-MD-EXP001` 的 136 个文件** | **0 失配**（执行前、后各一次）⇒ **旧轮未被改动** |
| 研究档案结构校验 | `validate_structure.py` **22/22 PASS**；`RESEARCH_STATUS.md` 已由 `report_status.py` 重建 |

---

## 5. 每一份交付物的来源

| 交付物 | 生成者 | 是身份的成员？ |
|---|---|---|
| `results/*.csv`（E1–E4、V2、清单） | `src/md_e1..md_e4.m`、`tools/md_v2_learned_prior.m`、`tools/r0_fit_inventory.py` | `EST` / `XCHK` |
| `checks_original.txt` / `checks_diagnostic.txt` / `checks.txt` | `src/md_checks.m` | `XCHK` |
| `evidence/checks_python.txt` | `tools/r1_checks_python.py` + `tools/md_py_ref.py` | `XCHK` |
| `evidence/legacy_strict_verdict.txt` | `tools/r0_strict_verdict.py` | `XCHK` |
| `evidence/mutation_test.txt` | `tools/r4_mutation_test.py` | `XCHK` |
| `report/CLAIM_EVIDENCE.csv` | `tools/r5_claim_evidence.py`（**由交付文件生成**） | `XCHK` |
| `report/*.md`（本报告、偏离表、V1–V8、P2_DECISION） | 人/代理撰写 | ✘（报告不参与身份） |
| `logs/run_all.log`、`logs/mem_samples.csv` | 正式执行 | ✘（产物不参与身份） |
| `figures/*` | `src/md_figures.m` | `PRES` |
