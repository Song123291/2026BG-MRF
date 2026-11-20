# 初始化报告：research-algorithm-lifecycle Skill 与研究档案

日期：2026-11-13
执行者：Claude Code（`research-algorithm-lifecycle` Skill 的首次初始化）
工作区：`<WORKTREE>`

---

## 1. 创建了哪些文件

### 1.1 Skill（`.claude/skills/research-algorithm-lifecycle/`，并镜像到 `.agents/skills/`）

| 文件 | 作用 |
|---|---|
| `SKILL.md` | 闭环工作模式；适用/不适用场景；Codex / Claude Code / 研究者三方分工与决策权；16 条全局强制规则；8 状态机；阶段 A–H 执行流程；固定 8 段报告结构；与既有 7 个 Skill 的协作边界 |
| `references/algorithm-table-schema.md` | 算法表 **14 字段**强制 schema；版本号规则（minor/major）；变更登记四要素；**理论待核验（THEORY_UNVERIFIED）**处理规则；代码映射要求 |
| `references/state-machine.md` | 8 状态定义；**合法迁移表**；四组语义红线；各状态的必备证据；VERIFIED 七件套；迁移记录格式 |
| `references/verification-layers.md` | L1 程序 / L2 算法 / L3 实验 / L4 统计 / L5 科研论断 五层验证；论断五级分类与允许措辞；失败处理 |
| `references/parameter-consistency.md` | **16 项必填配置快照**；P1–P8 审计规则；四方一致性检查（算法表↔代码↔配置↔协议）；参数登记表格式；历史快照禁覆盖；初值≠固定值的三种违规写法 |
| `references/experiment-card.md` | 任务卡 **13 字段**；授权分级（AUTO / CONFIRM / BLOCKED）与「四个不修改」硬边界；种子与数据泄漏；完成判据的可机检性 |
| `references/report-spec.md` | 研究进度报告固定 8 段规格，含各段的可机检要求 |
| `references/invocation-examples.md` | 可复制执行的调用示例：6 类自然语言指令 + 6 类命令行 + 7 条典型错误用法 |
| `scripts/ralib.py` | 共享库：stdlib-only YAML 子集解析/回写、JSON 读写、SHA-256、路径解析、共享 schema 常量、检查报告器 |
| `scripts/validate_structure.py` | 档案 + Skill 自身结构校验（22 项） |
| `scripts/audit_parameters.py` | 四方参数一致性审计（19 项） |
| `scripts/check_state_transitions.py` | 状态迁移合法性 + 各状态证据齐备性 |
| `scripts/verify_ledger.py` | 验证账本**按 ID 闭合**审计 |
| `scripts/report_status.py` | 由 `INDEX.json` 重建 `RESEARCH_STATUS.md`（带陈旧检测） |
| `scripts/new_experiment.py` | 新建实验：任务卡 + 快照骨架 + 运行目录 + 注册表登记（拒覆盖） |
| `scripts/freeze_config.py` | 执行前冻结：逐文件 SHA-256 + 全快照 `config_hash`（拒覆盖） |
| `scripts/selftest_yaml.py` | YAML 子集解析/回写往返自检 |
| `scripts/selftest_checks.py` | **负向自检**：16 类缺陷必须被检出 + 干净档案必须全绿 |
| `scripts/audit_skills.py` | 审计 Skill 套件：frontmatter 合法性、引用文件存在性、脚本可编译、跨 Skill 引用、镜像一致性 |
| `scripts/sync_skill_mirrors.py` | 同步 `.claude/skills` → `.agents/skills`，按运行时（Claude `.claude/skills` / Codex `.Codex/skills`）改写路径 |
| `templates/` | 算法表 MD、算法表 LaTeX、任务卡、配置快照、进度报告、验证记录条目（6 个） |

### 1.2 研究档案（`00_research/`）

`ALGORITHM_BASELINE.md`（3 个基线的 14 字段算法表）、`EXPERIMENT_REGISTRY.md`、
`PARAMETER_REGISTRY.yaml`（21 个参数，来源精确到 文件:行 / 标准表号）、
`VERIFICATION_LEDGER.md`（7 条 claim）、`OPEN_ISSUES.md`（5 条 TIV + 7 条 OI）、
`CHANGELOG.md`、`RESEARCH_STATUS.md`（脚本生成）、`INDEX.json`（结构化唯一事实源）、
`runs/<EXP-ID>/`（任务卡 + 配置快照 + 冻结哈希清单）。

### 1.3 未修改

未触碰任何既有算法、代码、配置、实验结果或历史轮次目录；
未重算、未覆盖任何历史原始数据。

---

## 2. 实现了哪些检查

| 检查器 | 项数 | 检查内容 |
|---|---:|---|
| `validate_structure.py` | 22 | 档案文件齐全非空；`INDEX.json` 可解析且必需键齐全；基线/实验/claim ID 唯一；实验状态合法；算法表含 14 字段；参数登记表可解析、参数名唯一、条目四字段齐全；账本与索引 claim ID 双向一致；`RESEARCH_STATUS.md` 未陈旧；实验运行目录存在；`SKILL.md` frontmatter 合法且名实相符；references/scripts/templates 非空；**所有脚本可编译** |
| `audit_parameters.py` | 19 | 快照存在可解析；**16 项必填齐全**；算法版本已登记；快照参数全部在登记表内；基线声明的必用参数齐全；**可学习参数未被写成固定值**（按 scope 判定）；`config_hash` 重算一致；调参集与留出集分离；种子区间互不重叠 |
| `check_state_transitions.py` | 3(+N) | 迁移表合法性；history 首条必须自 `PLANNED` 起；逐条 from/to 衔接；当前状态与末条 history 一致；各状态专属证据齐备（VERIFIED 查七件套并验证证据文件真实存在） |
| `verify_ledger.py` | 5(+N) | 账本 ↔ 索引 claim ID 双向闭合；每条 claim 的级别合法、陈述非空、引用实验存在、证据文件在磁盘上；论断级别与实验状态匹配（FACT_VERIFIED/CONDITIONAL 须有 VERIFIED 实验，PRELIMINARY 须有 EXECUTED/VERIFIED）；**每个 VERIFIED 实验都被至少一条 claim 引用**；无 claim 依赖 SUPERSEDED 实验 |

---

## 3. 哪些功能**实际测试通过**

| 功能 | 测试方式 | 结果 |
|---|---|---|
| Skill 可被发现与调用 | Claude Code 运行时技能列表中出现 `research-algorithm-lifecycle` | **通过** |
| YAML 子集解析/回写 | `selftest_yaml.py`：18 个构造 + 全量往返 | **通过** |
| 四个检查器（干净档案） | `selftest_checks.py`：合成最小合法档案 | **4/4 全绿** |
| 四个检查器（缺陷档案） | `selftest_checks.py`：16 类注入缺陷 | **16/16 全部被检出**（非法迁移、状态与 history 不符、VERIFIED 缺证据、证据文件不存在、claim 引用未知实验、FACT_VERIFIED 挂在非 VERIFIED 实验上、账本多出 claim、参数未登记、可学习参数写成 fixed、config_hash 被篡改、调参与留出集相同、必用参数缺失、基线未登记、档案文件缺失、算法表缺字段） |
| 真实档案体检 | 四个检查器跑 `00_research/` | **49/49 PASS** |
| 状态页生成与陈旧检测 | `report_status.py` / `--check` | **通过**（标记哈希与 `INDEX.json` 一致） |
| 新建实验（写路径） | 临时副本上 `new_experiment.py` | **通过**（生成卡/快照/目录/登记） |
| 重复登记被拒 | 同上，再跑一次 | **通过**（退出码 1，不覆盖） |
| 配置冻结（写路径） | `freeze_config.py` 写入 `source_sha256.csv` 与 `config_hash` | **通过** |
| 未填快照被执行门拦住 | `audit_parameters.py` 对模板骨架 | **通过**（正确 FAIL：缺必用参数/缺 learning_mode/未分离数据集） |
| 文件编码 | 38 个文件全量 UTF-8 扫描 | **全部干净**（修掉 5 个替换字符） |
| 脚本可编译 | `validate_structure.py` 内置 `py_compile` | **12/12 通过** |
| Skill 套件审计 | `audit_skills.py`：8 个项目 Skill 逐项机检 | **80 PASS / 0 FAIL / 0 WARN** |
| 插件包审计 | 同上，扫 Anthropic `anthropic-skills` 插件包 10 个 Skill | **81 PASS / 0 FAIL / 5 WARN**（5 条均为对第三方内容的**观察**：4 个 Skill 描述缺触发语、1 个 Skill 派发 8 个未被正文点名的脚本） |
| 镜像同步 | `sync_skill_mirrors.py` + `--check` | **通过**（36 文件同步，0 漂移） |
| 镜像按运行时改写 | `.agents` 副本用 `.Codex/skills/...` 路径 | **通过**（脚本/参考逐字节相同，文本文件仅路径前缀不同） |

**开发过程中被自检抓到的真实缺陷**（已修）：
1. YAML 解析器游标不前进 ⇒ 块标量处死循环；
2. 解析器吞掉序列项的兄弟键；
3. dumper 把 `"42"` 写成 `42`、把多行串写成非法单行引号串；
4. `audit_parameters.py` 的 P3 规则**未按 scope 限定** ⇒ 把不属于该基线的可学习参数误判为违规；
5. `audit_skills.py` 的镜像比对过严 ⇒ 把 `.Codex` vs `.claude` 的**有意的**路径差异误判为漂移；
6. `audit_skills.py` 三处启发式误报（把 `__init__.py` 当文档、把 npm 包名当 Skill 名、把 `use this skill any time` 当无触发语）；
7. 本 Skill 自身的 `SKILL.md` 未逐个点名其派发文件（9 个文件未被正文引用）⇒ 已补全文件地图；
8. 镜像在新增脚本后未同步（我自己引入的陈旧）。

---

## 4. 还有哪些功能**尚未验证**

| 项 | 状态 | 说明 |
|---|---|---|
| 五层验证中的 **L2 算法验证**（逐式核对代码↔算法表） | **未实现自动化** | 目前只有 `code_mapping` 的**存在性**检查（字段是否含代码定位串），没有逐式的自动比对器。需人工或另写工具 |
| L4 统计验证的自动复算 | **未实现** | `verify_ledger.py` 只核证据文件存在与 ID 闭合；**不重算** bootstrap 区间或效应量。重算需按各轮口径单独写复核器（如 OI-003 所列） |
| MATLAB 侧复核器重跑 | **未执行** | 初始化时未运行 `tests/ns_recompute_checks.m`；NTN 轮的 VERIFIED 依据的是**原始轮次落盘的判决记录**及其证据可达性，不是本次重跑 |
| 历史轮次迁移 | **未做** | 176 个历史轮次只有 1 个够格（见 OI-001）；其余仅登记为「未经本协议复核」 |
| 并发/锁 | **未做** | 脚本假定单进程写档案；无文件锁 |
| YAML 子集的完整 YAML 兼容性 | **明确不支持** | 锚点、别名、标签、多文档、流式映射跨行均不支持；用到这些语法的文件会报错而不是被误解析 |
| 云端/远程主机 | **未测** | 只在本机 Windows + 本机 Python 上实测 |

---

## 5. 初始化时做出的关键判断（供复核）

1. **NTN 轮 → VERIFIED**：依据是机器判决文件（40 项编号检查 / 55 条 PASS）、36 文件身份清单、种子零重叠、6 个故障夹具（正控 + 负控），且 checks.txt 引用的证据文件经逐条核对全部存在。
2. **MRF 收益机制轮 → EXECUTED（不是 VERIFIED）**：证据其实很强（4032 槽位、failed=0、非有限=0、协议先于结果冻结、代码哈希落盘），但**没有独立复核判决文件** ⇒ 4 条 claim 只能是 `PRELIMINARY`。**证据充分 ≠ 有判决记录。** 另须随结论带出：BP 未收敛 7207 次、项目信道为已暴露的探索性数据。
3. **176 个历史轮次一律不因文档自述而认定已验证**：按产物结构分类，76 个无结构化产物、97 个仅有 src+results、1 个仅 results、1 个缺身份清单、**仅 1 个**具备完整证据结构。
4. **两个历史实验的快照标 `RECONSTRUCTED_POST_HOC`**：执行当时没有连续冻结的快照文件，事后重建不得冒充执行时冻结（OI-007）。
5. **生产基线 `ALG-BGMRF-UAMP5-v1.0` 的 14 字段已补齐**，但其「四臂是先验适配派生版」的逐式等价性未核验 ⇒ 登记为 `TIV-001`；`BGM-001`（BG+MRF 优于四臂）标为**待登记 claim**，尚无实验。

---

## 6. 后续用法（最短路径）

```bash
PY="<USER>/.venv-html-to-docx/Scripts/python.exe"
S="<WORKTREE>/.claude/skills/research-algorithm-lifecycle/scripts"

"$PY" "$S/validate_structure.py" && "$PY" "$S/check_state_transitions.py" && \
"$PY" "$S/verify_ledger.py" && "$PY" "$S/audit_parameters.py"

"$PY" "$S/new_experiment.py" --id EXP-YYYYMMDD-NN --title "..." \
  --baseline ALG-XXX-v1.0 --purpose "..." --hypothesis "..."
```

日常用法：把 Codex 的算法表和新的实验要求交给 Claude Code，并指明
「使用 research-algorithm-lifecycle skill」。自然语言指令样例见
`.claude/skills/research-algorithm-lifecycle/references/invocation-examples.md`。
