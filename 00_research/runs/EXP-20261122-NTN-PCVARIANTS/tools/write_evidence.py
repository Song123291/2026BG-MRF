#!/usr/bin/env python
# WRITE_EVIDENCE.PY -- THE ROUND's EVIDENCE ARTEFACTS.
#
# IDENTITY: EXP-20261122-NTN-PCVARIANTS
#
# THREE ARTEFACTS:
#   1. evidence/beta0_branch_defect.md   THE BYTE FACT THAT CHANGED THE
#      BRIEF (the unrepaired `v3_pc_mstep.m` DIES on the beta == 0 branch),
#      WITH THE REPRODUCTION.
#   2. evidence/implementation_identity.csv   THE SHA-256 OF EVERY ARM
#      IMPLEMENTATION FILE, **THIS ROUND's COPY AGAINST ITS UPSTREAM
#      SOURCE** (the two must be bit-identical) -- THE REGISTRATION GAP
#      THAT THE TWO PARENT ROUNDS LEFT OPEN.
#   3. evidence/figure_qa.csv   (WRITTEN BY tools/fig_qa.py)
import csv
import hashlib
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-PCVARIANTS")
EVID = os.path.join(RUN, "evidence")
PCREL_SRC = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-PCREL", "src")
TSR_SRC = os.path.join(ROOT, "项目迁移", "experiments",
                       "TDLC_SIX_ARM_REPAIRED_RERUN_20261111", "src")
V3_SRC = os.path.join(ROOT, "项目迁移", "experiments",
                      "CONTINUOUS_REPAIR_V3_20261110", "src")
if not os.path.isdir(EVID):
    os.makedirs(EVID)


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


rows = []
for name in ("tsr_pc_arm_repair.m", "tsr_pc_mstep_repair.m"):
    mine = os.path.join(RUN, "src", name)
    pc = os.path.join(PCREL_SRC, name)
    tsr = os.path.join(TSR_SRC, name)
    rows.append({
        "the_file": name,
        "the_sha256_of_this_rounds_copy": sha(mine),
        "the_bytes": str(os.path.getsize(mine)),
        "the_source_of_the_copy": "EXP-20261122-NTN-PCREL/src",
        "the_sha256_of_the_pcrel_source": sha(pc),
        "the_identity_with_the_pcrel_source": "IDENTICAL" if sha(mine) == sha(pc) else "DIFFERENT",
        "the_upstream_origin": "项目迁移/experiments/TDLC_SIX_ARM_REPAIRED_RERUN_20261111/src",
        "the_sha256_of_the_upstream_origin": sha(tsr),
        "the_identity_with_the_upstream_origin": "IDENTICAL" if sha(mine) == sha(tsr) else "DIFFERENT",
    })
# THE UNREPAIRED M STEP (THE FILE THAT IS **BROKEN** ON THE beta == 0 BRANCH)
v3 = os.path.join(V3_SRC, "v3_pc_mstep.m")
rows.append({
    "the_file": "v3_pc_mstep.m (the UNREPAIRED M step; NOT used by this round)",
    "the_sha256_of_this_rounds_copy": "",
    "the_bytes": str(os.path.getsize(v3)),
    "the_source_of_the_copy": "项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110/src",
    "the_sha256_of_the_pcrel_source": "",
    "the_identity_with_the_pcrel_source": "",
    "the_upstream_origin": "项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110/src",
    "the_sha256_of_the_upstream_origin": sha(v3),
    "the_identity_with_the_upstream_origin": "",
})

out = os.path.join(EVID, "implementation_identity.csv")
with io.open(out, "w", encoding="utf-8", newline="") as fh:
    wr = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
    wr.writeheader()
    for r in rows:
        wr.writerow(r)
print("EVIDENCE: %s (%d rows)" % (out, len(rows)))
for r in rows:
    print("  %-40s %s | pcrel: %s | upstream: %s"
          % (r["the_file"][:40], r["the_sha256_of_this_rounds_copy"][:12] or "-",
             r["the_identity_with_the_pcrel_source"] or "-",
             r["the_identity_with_the_upstream_origin"] or "-"))

# ---- THE BYTE FACT ------------------------------------------------------
NOTE = """# 证据：未修复的 `v3_pc_mstep.m` 在 `beta == 0` 分支上**崩溃**（本轮的执行前发现）

- **轮次**: `EXP-20261122-NTN-PCVARIANTS`
- **性质**: **执行前的字节事实**，它改变了任务简报的一处说法（简报说「`v3_pc_mstep.m` 里**已有**闭式可分分支 ⇒ 只需把 `cfg.beta` 置 0」）。
- **事实**: 该分支**存在**，但它 **没有给输出量 `nsw` 赋值**：

  ```
  if beta==0
      % THE SEPARABLE CASE: THE EXACT CLOSED FORM alpha_k = (a+1)/(e_k+b)
      anew = (a+1) ./ (w + b);
      q_after = v3_pc_qc(anew, anew, w, a, b);
      info = struct('sweeps',0,'closed_form',true,'max_rel_step',0, ...
          'q_decrease', q_after<q_before);
      return                       % <-- `nsw` IS NEVER ASSIGNED
  end
  ```

  于是调用方死在 *"Output argument nsw (and possibly others) not assigned a value"*。
  该分支在 V3 轮**从未被执行过**（那个轮次的每一个配置都是 `beta = 0.5`），所以它躲过了当时的审计。

- **处置**: `beta = 0` 这条臂改用 **2026-11-15 的修复版** M 步（`tsr_pc_mstep_repair.m`），
  它**只补上了这一处赋值**（`nsw = 0;`），**`beta > 0` 的路径逐字节未变**。
- **为什么这不构成「换引擎 ⇒ 与上游不可比」的风险**：门 `M11` 用**逐位复现**消掉了它——
  本轮用修复版引擎重跑的 `b = 0.01` 臂，在 **280/280 个槽位**上与上游交付行的
  `h_hat` **SHA-256 逐位相同**（见 `checks.txt` 的 M11 行）。
- **本轮如何证明 `beta = 0` 真的走了那个可分离分支**：
  - 门 `M14a`：**8400 个轮次**全部为 **0 次坐标扫描**（可分离闭式分支不扫描）；
  - 门 `D6`（DEV）：`max |eta(t) - alpha(t-1)| = 0`（**逐位为 0**）⇒ 该臂**真的**没有邻接耦合；
  - 门 `M14b`：另外三条**耦合**臂在 **25200 个轮次**上每次都扫描（`> 0`）。
- **本轮对上游零写入**：两轮上游的交付件与冻结件**一个字节都没动**。
"""
with io.open(os.path.join(EVID, "beta0_branch_defect.md"), "w",
             encoding="utf-8", newline="\n") as fh:
    fh.write(NOTE)
print("EVIDENCE: %s" % os.path.join(EVID, "beta0_branch_defect.md"))
