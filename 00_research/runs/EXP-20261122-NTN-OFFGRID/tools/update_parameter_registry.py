#!/usr/bin/env python
# UPDATE_PARAMETER_REGISTRY.PY -- REGISTER THIS ROUND's NEW PARAMETERS.
#
# IDENTITY: EXP-20261122-NTN-OFFGRID
#
# USAGE:
#   python update_parameter_registry.py
#
# THE AUDIT GATE (audit_parameters.py, check P1) REQUIRES EVERY PARAMETER
# IN THE CONFIG SNAPSHOT's `parameters:` SECTION TO EXIST IN
# 00_research/PARAMETER_REGISTRY.yaml. THIS ROUND INTRODUCES FOUR NEW
# PARAMETERS (THE OFF-GRID / FRACTIONAL-DELAY CONTRAST DESIGN); THEY ARE
# APPENDED HERE WITH THEIR SOURCE AND THEIR LEARNING STATUS.
#
# THE APPEND IS IDEMPOTENT: A PARAMETER THAT IS ALREADY REGISTERED IS
# NOT DUPLICATED.
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
REG = os.path.join(DEFAULT_ROOT, "00_research", "PARAMETER_REGISTRY.yaml")
SRC = "00_research/runs/EXP-20261122-NTN-OFFGRID"

NEW = """
  # ---------- EXP-20261122-NTN-OFFGRID (the off-grid / fractional-delay
  # mismatch control of ALG-SIXARM-REPAIRED-v1.0) ------------------------
  - name: og_split_model
    default: "energy_preserving_fractional_bin_split"
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/og_split.m and card.md Sec.2.1"
    notes: "连续 (delay, Doppler) 真值到**分数格**的表示：每条射线的四个候选格权重为 √(1−fr)√(1−rn)、√(fr)√(1−rn)、√(1−fr)√(rn)、√(fr)√(rn)，**能量严格守恒**（四个权重平方和 = 1 ⇒ ‖H_cont‖² == ‖H_grid‖²，门 M2）；分数部分为零时 `H_cont` 与 `H_grid` **逐位相同**。这是 `EXP-20261122-NTN-CFORESID` 已登记的 `split` 模型（**同一约定**，不是新发明的口径）；劈裂只把占用的格数从 8–12 增到 14–20 ⇒ **稀疏性没有被破坏**，本轮仍是**单因子**对照"

  - name: og_score_cont
    default: "og_score_cont"
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/og_score_cont.m"
    notes: "**连续口径的评分器**（本轮新写）：对**连续真值**评分。它在**真值恰在格上时**与冻结评分器 `nt6_score` **浮点完全相等**（门 M1，**完全相等，不是「接近」**）⇒ 它是冻结评分器的**忠实推广**，而不是换了一套约定。两个口径在**同一份观测上同时计算**（每槽位两列）⇒ 「只换评分/目标口径」是**严格成立**的"

  - name: og_worlds
    default: "GRID+OFFGRID"
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/og_config.m (C.og.worlds) and card.md Sec.2"
    notes: "两个世界：`GRID`（观测由**整数格真值**生成，**逐位就是上游程序**，门 M5/M6）与 `OFFGRID`（观测由**连续真值**的分数格劈裂生成）。两个世界用**同一批臂、同一批信道、同一批观测/算子/噪声种子、同一 30 轮外层预算、同一 SNR 网格** ⇒ **唯一变的是「真值口径 ⇒ 观测口径」**"

  - name: og_max_num_comp_threads
    default: 6
    learnable: false
    unit: "threads"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/og_config.m (C.og.max_num_comp_threads); tools/run_shards.sh pins MKL_DYNAMIC=FALSE and OMP_DYNAMIC=FALSE"
    notes: "**复现要求**：观测的输入哈希对 BLAS 线程数敏感（末位的求和次序随线程数改变），上游的哈希**只在本机 MATLAB 默认线程数 6 下复现** ⇒ 该档位是本轮**身份**的一部分，不是性能旋钮（门 M12）"
""" % (SRC, SRC, SRC, SRC)


def main():
    with io.open(REG, encoding="utf-8") as fh:
        text = fh.read()
    added = []
    for chunk in NEW.strip("\n").split("\n\n"):
        name = chunk.split("name: ")[1].split("\n")[0].strip()
        if ("- name: %s\n" % name) in text:
            continue
        text = text.rstrip("\n") + "\n\n" + chunk + "\n"
        added.append(name)
    text = re.sub(r"^updated: \d{4}-\d{2}-\d{2}$", "updated: 2026-11-23",
                  text, count=1, flags=re.MULTILINE)
    with io.open(REG, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    print("REGISTRY: %s (%d parameters added: %s)"
          % (REG, len(added), ", ".join(added) if added else "none"))


if __name__ == "__main__":
    main()
