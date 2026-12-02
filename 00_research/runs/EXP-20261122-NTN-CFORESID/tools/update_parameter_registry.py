#!/usr/bin/env python
# UPDATE_PARAMETER_REGISTRY.PY -- REGISTER THIS ROUND's NEW PARAMETERS.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python update_parameter_registry.py
#
# THE AUDIT GATE (audit_parameters.py, check P1) REQUIRES EVERY PARAMETER
# IN THE CONFIG SNAPSHOT's `parameters:` SECTION TO EXIST IN
# 00_research/PARAMETER_REGISTRY.yaml. THIS ROUND INTRODUCES FIVE NEW
# PARAMETERS (THE RESIDUAL-CFO CONTRAST DESIGN); THEY ARE APPENDED HERE
# WITH THEIR SOURCE AND THEIR LEARNING STATUS.
#
# THE APPEND IS IDEMPOTENT: A PARAMETER THAT IS ALREADY REGISTERED IS
# NOT DUPLICATED.
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
REG = os.path.join(DEFAULT_ROOT, "00_research", "PARAMETER_REGISTRY.yaml")
SRC = "00_research/runs/EXP-20261122-NTN-CFORESID"

NEW = """
  # ---------- EXP-20261122-NTN-CFORESID (the residual public-Doppler
  # compensation-error contrast of ALG-SIXARM-REPAIRED-v1.0) -------------
  - name: cfo_residual_model
    default: "every ray's Doppler is displaced by df in the receiver's frame; the integer path-gain map is re-quantised there; the CHANNEL OF RECORD is NOT changed"
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/card.md Sec.3 and Sec.6.1"
    notes: "本轮唯一的自变量。**不是**频偏估计器：**没有**捕获/跟踪/插值、**没有** ICI、**没有**分数格（off-grid）失配模型。代理目标是整数格路径增益地图（OI-008），它**无法**表达连续多普勒的分数格泄漏 ⇒ 本轮只测**整数格位移**这一分量"

  - name: cfo_quantisation_models
    default: "snap (the upstream's own round() rule) and split (the energy-preserving fractional-bin split g*sqrt(1-frac), g*sqrt(frac))"
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/card.md Sec.6.1 and src/cfo_scene.m (the model branch)"
    notes: "两种量化模型是**同一物理含义的两种实现**；`split` 是对模型本身选择的稳健性检查（它连续、能量守恒 ⇒ SNR 不变；`snap` 与上游自己的 round() 规则逐字一致）"

  - name: cfo_condition_ids
    default: "A_IDEAL (df=0), B_DF001, B_DF005, B_DF010, B_DF020, B_DF117 (= dnu), C_E005 (per-case U(-5,+5) Hz), C_E020 (per-case U(-20,+20) Hz), B_DF020_SPLIT (df=20 Hz, the split model)"
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/cfo_config.m (local_conditions) and card.md Sec.6.2"
    notes: "117.1875 Hz = dnu = df_Hz/N = 15000/128，是**栅格滑移**地标（全部射线整移一格）。条件 C 的随机残差是**声明的**有界零均值估计误差模型，**不是**任何同步器的实测误差分布"

  - name: cfo_random_seed_offset
    default: 7070701
    learnable: false
    unit: "-"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/cfo_config.m (C.cfo.random_seed_offset)"
    notes: "逐信道随机残差的**专用** RNG 流的种子偏移：种子 = 该槽位的噪声种子 + 本偏移 ⇒ 与噪声流独立、逐信道可复现、**不与噪声种子区间冲突**"

  - name: cfo_max_num_comp_threads
    default: 6
    learnable: false
    unit: "threads"
    scope: [ALG-SIXARM-REPAIRED-v1.0]
    source: "%s/src/cfo_config.m (C.cfo.max_num_comp_threads); tools/probe_threads.m is the 1..32 scan"
    notes: "**复现要求**：观测的输入哈希对 BLAS 线程数敏感（末位的求和次序随线程数改变），上游的哈希**只在本机 MATLAB 默认线程数 6 下复现** ⇒ 该档位是本轮**身份**的一部分，不是性能旋钮"
""" % (SRC, SRC, SRC, SRC, SRC)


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
    text = text.replace("updated: 2026-11-13", "updated: 2026-11-22", 1)
    with io.open(REG, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    print("REGISTRY: %s (%d parameters added: %s)"
          % (REG, len(added), ", ".join(added) if added else "none"))


if __name__ == "__main__":
    main()
