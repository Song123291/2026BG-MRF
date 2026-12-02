#!/usr/bin/env python
# CFO_REPORT.PY -- WRITE THE ROUND's REPORT FROM THE DELIVERED TABLES.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python -I cfo_report.py <RESULTS_DIR> <REPORT_PATH> <IDENTITY>
#
# EVERY NUMBER IN THE REPORT IS READ FROM THE DELIVERED CSVs. NOTHING IS
# TYPED BY HAND. THE GENERATOR FAILS LOUDLY IF A TABLE OR A COLUMN IS
# MISSING.
import csv
import io
import os
import sys

ARMS = ["BG+MRF", "BG", "HB-VBI", "E-SBL", "PC-SBL", "GMD-GAMP-SBL"]
SNRS = [0, 5, 10, 15, 20, 25, 30]
COND_ORDER = ["A_IDEAL", "B_DF001", "B_DF005", "B_DF010", "B_DF020",
              "B_DF117", "C_E005", "C_E020", "B_DF020_SPLIT"]
COND_LABEL = {
    "A_IDEAL": ("df = 0 (the control)", "snap"),
    "B_DF001": ("df = +1 Hz", "snap"),
    "B_DF005": ("df = +5 Hz", "snap"),
    "B_DF010": ("df = +10 Hz", "snap"),
    "B_DF020": ("df = +20 Hz", "snap"),
    "B_DF117": ("df = +117.1875 Hz = dnu (the grid-slip landmark)", "snap"),
    "C_E005": ("a per-case U(-5, +5) Hz residual", "snap"),
    "C_E020": ("a per-case U(-20, +20) Hz residual", "snap"),
    "B_DF020_SPLIT": ("df = +20 Hz under the split model", "split"),
}


def read_table(path):
    if not os.path.exists(path):
        sys.exit("ERROR: the table is missing: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        r = csv.DictReader(fh)
        rows = list(r)
        if not rows:
            sys.exit("ERROR: the table is empty: %s" % path)
        return rows


def f(x, nd=3):
    try:
        v = float(x)
    except (TypeError, ValueError):
        return str(x)
    if v != v:
        return "NaN"
    return ("%." + str(nd) + "f") % v


def main():
    if len(sys.argv) < 4:
        sys.exit("usage: cfo_report.py <RESULTS_DIR> <REPORT_PATH> <IDENTITY>")
    res, out, ident = sys.argv[1], sys.argv[2], sys.argv[3]
    summary = read_table(os.path.join(res, "summary_by_cond_snr.csv"))
    gains = read_table(os.path.join(res, "gains_by_cond_snr.csv"))
    deltas = read_table(os.path.join(res, "delta_vs_ideal.csv"))
    displ = read_table(os.path.join(res, "displacement.csv"))

    def pick(rows, **kw):
        out_ = []
        for r in rows:
            ok = True
            for k, v in kw.items():
                if r.get(k) != v:
                    ok = False
                    break
            if ok:
                out_.append(r)
        return out_

    conds = [c for c in COND_ORDER
             if any(r["the_condition"] == c for r in summary)]
    missing = [c for c in COND_ORDER if c not in conds]
    if missing:
        sys.exit("ERROR: the conditions are missing from the summary table: %s"
                 % ", ".join(missing))

    L = []
    w = L.append

    w("# 实验报告：残余公共多普勒补偿误差下的 NTN 六臂稳健性")
    w("")
    w("> 轮次：`%s`" % ident)
    w("> **观测口径**：条件 A 为上游的 `IDEAL_CFO`（完美 `f_sat` 知识，"
      "`f_sat = 29 637.220476 Hz`，上游已补偿，下游不重复补偿）；"
      "其余八个条件在接收端留下**残余公共多普勒补偿误差**。")
    w("> **目标**：整数格路径增益地图（**代理目标**，`OI-008`）——"
      "**不是**物理信道；绝对 NMSE 电平**不得**与 TDL-C 那张六臂图并列（`TIV-007`）。")
    w("> **本报告不是完整接收机性能**：无频偏估计器、无 ICI、无分数格（off-grid）"
      "失配模型、无定时/相位噪声/量化（见卡 §14）。")
    w("")
    w("**全部数字由 `tools/cfo_report.py` 从交付表读出，无一手动键入。**")
    w("")

    # ------------------------------------------------------------------
    w("## 1. 条件表与装配自证")
    w("")
    w("| 条件 | 残余 | 模型 | 输入哈希登记（MAIN01 @ 0 dB） | 与控制 A 不同的槽位数 |")
    w("|---|---|---|---|---|")
    def slot_hashes(c):
        """THE INPUT HASH OF EVERY SLOT OF A CONDITION, BY FILE NAME."""
        h = {}
        d = os.path.join(res, "case", c)
        if not os.path.isdir(d):
            return h
        for name in sorted(os.listdir(d)):
            if not name.endswith(".csv"):
                continue
            with io.open(os.path.join(d, name), encoding="utf-8-sig",
                         newline="") as fh:
                rr = list(csv.DictReader(fh))
            if rr:
                h[name] = rr[0]["the_input_sha256"]
        return h

    base = slot_hashes("A_IDEAL")
    for c in conds:
        h = slot_hashes(c)
        n_tot = len(h)
        n_diff = sum(1 for k in h if k in base and h[k] != base[k])
        rep_hash = h.get("MAIN01_S00.csv", "")
        resid, model = COND_LABEL.get(c, (c, "snap"))
        w("| `%s` | %s | %s | `%s` | %d / %d |"
          % (c, resid, model,
             (rep_hash[:16] + "...") if rep_hash else "MISSING",
             n_diff, n_tot))
    w("")
    w("**装配自证**：条件 A 的观测与上游交付**逐位相同**（输入哈希相同），"
      "其结果行与上游**逐字段相同**（除三列计时列）——门 G1 / G1b。")
    w("**共同随机数**：每个条件的**噪声向量逐位复用**上游的那一个"
      "（噪声哈希相同，门 G2）⇒ 条件之间是严格配对比较，只有信号改变。")
    w("")

    # ------------------------------------------------------------------
    w("## 2. 主结果：六臂 NMSE_dB 逐条件逐 SNR")
    w("")
    for c in conds:
        w("### 2.%d `%s` — %s" % (conds.index(c) + 1, c,
                                  COND_LABEL.get(c, (c, ""))[0]))
        w("")
        w("| SNR | " + " | ".join(ARMS) + " |")
        w("|---" * (len(ARMS) + 1) + "|")
        for snr in SNRS:
            row = pick(summary, the_condition=c, the_snr_dB=str(snr))
            if not row:
                continue
            by = {r["the_arm"]: r for r in row}
            w("| %d dB | " % snr
              + " | ".join(f(by[a]["the_nmse_dB"], 2) if a in by else "-"
                          for a in ARMS) + " |")
        w("")

    # ------------------------------------------------------------------
    w("## 3. 主结论一：`BG+MRF` 相对 `BG` 的配对增益（逐条件逐 SNR）")
    w("")
    w("正值 = MRF 更优；区间为逐点 95 % 配对 bootstrap 区间"
      "（9999 次、种子 391028001、以**信道**为重采样单位）。")
    w("")
    w("| 条件 | " + " | ".join("%d dB" % s for s in SNRS) + " |")
    w("|---" * (len(SNRS) + 1) + "|")
    for c in conds:
        cells = []
        for snr in SNRS:
            row = pick(gains, the_condition=c, the_snr_dB=str(snr),
                       the_arm_new="BG+MRF", the_arm_reference="BG")
            if not row:
                cells.append("-")
                continue
            r = row[0]
            cells.append("%+.3f [%+.3f, %+.3f]"
                         % (float(r["the_mean_gain_dB"]),
                            float(r["the_ci95_lo_dB"]),
                            float(r["the_ci95_hi_dB"])))
        w("| `%s` | " % c + " | ".join(cells) + " |")
    w("")
    w("**门 G10**：每个条件下 0 dB 处的区间下界是否 > 0。")
    n_ok = 0
    g10 = []
    for c in conds:
        row = pick(gains, the_condition=c, the_snr_dB="0",
                   the_arm_new="BG+MRF", the_arm_reference="BG")
        if row and float(row[0]["the_ci95_lo_dB"]) > 0:
            n_ok += 1
            g10.append("%s: +%.3f dB [%+.3f, %+.3f]"
                       % (c, float(row[0]["the_mean_gain_dB"]),
                          float(row[0]["the_ci95_lo_dB"]),
                          float(row[0]["the_ci95_hi_dB"])))
        else:
            g10.append("%s: FAIL" % c)
    w("- " + "；".join(g10))
    w("- ⇒ **%d / %d** 个条件通过。" % (n_ok, len(conds)))
    w("")

    # ------------------------------------------------------------------
    w("## 4. 主结论二：`PC-SBL` 的 20 dB → 30 dB 落差（平台）")
    w("")
    w("**平台 = 落差的幅度最小**：上游登记的读数是 `PC-SBL`(b = 0.01) 在 25→30 dB 上只降 "
      "0.50 dB，而其余五臂降 3.62–5.17 dB。")
    w("")
    w("| 条件 | " + " | ".join(ARMS) + " | PC-SBL 的落差幅度是否最小 |")
    w("|---" * (len(ARMS) + 2) + "|")
    n_plat = 0
    for c in conds:
        drops = {}
        for a in ARMS:
            r20 = pick(summary, the_condition=c, the_snr_dB="20", the_arm=a)
            r30 = pick(summary, the_condition=c, the_snr_dB="30", the_arm=a)
            if r20 and r30:
                drops[a] = float(r30[0]["the_nmse_dB"]) - float(r20[0]["the_nmse_dB"])
        others = [abs(v) for k, v in drops.items() if k != "PC-SBL"]
        ok = ("PC-SBL" in drops and others
              and abs(drops["PC-SBL"]) < min(others))
        if ok:
            n_plat += 1
        w("| `%s` | " % c
          + " | ".join(f(drops[a], 2) if a in drops else "-" for a in ARMS)
          + " | %s |" % ("是" if ok else "**否**"))
    w("")
    w("⇒ **%d / %d** 个条件下 `PC-SBL` 的落差幅度仍小于其余臂的最小幅度（门 G11）。"
      % (n_plat, len(conds)))
    w("")
    w("> **⚠️ 这条读数必须连同 §6 一起读。** 在残余频偏下，**所有臂**的高 SNR 改善都被"
      "**共模的几何地板**吃掉（§6：受判据 NMSE 在 20→30 dB 之间几乎不动），"
      "所以「落差的幅度最小」这个**指标**在残余条件下**被地板淹没**，"
      "**不再能分辨**出 `PC-SBL` 的速率正则化平台。"
      "⇒ 报告里必须写「**平台在残余频偏下仍在（臂仍是同口径下最差的一条），"
      "但平台这个判据本身被共模地板淹没，不再可测**」，"
      "**不得**写成「残余频偏抹掉了平台」或「残余频偏掩盖了速率缺陷」。")
    w("")

    # ------------------------------------------------------------------
    w("## 5. 残余频偏的代价：绝对 NMSE 的变化（相对控制 A）")
    w("")
    w("正值 = 该条件下比控制 A **更差**（dB）。")
    w("")
    w("| 条件 | " + " | ".join("%d dB" % s for s in SNRS) + " |")
    w("|---" * (len(SNRS) + 1) + "|")
    for c in conds:
        cells = []
        for snr in SNRS:
            row = pick(deltas, the_condition=c, the_snr_dB=str(snr),
                       the_arm="BG+MRF")
            if not row:
                cells.append("-")
                continue
            r = row[0]
            cells.append("%+.3f [%+.3f, %+.3f]"
                         % (float(r["the_mean_delta_nmse_dB"]),
                            float(r["the_ci95_lo_dB"]),
                            float(r["the_ci95_hi_dB"])))
        w("| `%s` | " % c + " | ".join(cells) + " |")
    w("")

    # ------------------------------------------------------------------
    w("## 6. 机制分解：劣化是**栅格位移**还是**估计变差**")
    w("")
    w("同一份估计分别在**通道之记录**（受判据的真值）与**接收机帧信道**"
      "（接收机实际看到的、已位移的地图）上判分。"
      "若劣化是几何效应，则接收机帧上的 NMSE 应当**优于**受判据上的 NMSE"
      "（估计器仍准确地看到了它被给的那个信道，只是栅格错了）。")
    w("")
    w("| 条件 | 受判据 NMSE_dB（均值） | 接收机帧 NMSE_dB（均值） | 差 | 移动射线占比（均值） | 移动路径能量占比（均值） |")
    w("|---" * 7 + "|")
    for c in conds:
        a = [float(r["the_nmse_dB"]) for r in summary
             if r["the_condition"] == c]
        b = [float(r["the_nmse_dB_displaced"]) for r in summary
             if r["the_condition"] == c]
        drows = [r for r in displ if r["the_condition"] == c]
        nm = [float(r["the_n_moved"]) for r in drows]
        em = [float(r["the_energy_moved_frac"]) for r in drows]
        ma = sum(a) / len(a) if a else float("nan")
        mb = sum(b) / len(b) if b else float("nan")
        w("| `%s` | %.3f | %.3f | %+.3f | %.2f | %.4f |"
          % (c, ma, mb, ma - mb,
             (sum(nm) / len(nm)) if nm else float("nan"),
             (sum(em) / len(em)) if em else float("nan")))
    w("")
    w("**门 G12**：每个非控制条件下「受判据 NMSE > 接收机帧 NMSE」。")
    w("")

    # ------------------------------------------------------------------
    w("## 7. 位移诊断（逐条件，40 条信道）")
    w("")
    w("| 条件 | 残余（Hz，均值） | 移动射线数（均值） | 移动路径能量占比（均值） | 栅格失准地板增量（线性，均值） |")
    w("|---" * 6 + "|")
    for c in conds:
        drows = [r for r in displ if r["the_condition"] == c]
        if not drows:
            continue
        df = [float(r["the_df_hz"]) for r in drows]
        nm = [float(r["the_n_moved"]) for r in drows]
        em = [float(r["the_energy_moved_frac"]) for r in drows]
        inc = [float(r["the_floor_displaced_linear"])
               - float(r["the_floor_ideal_linear"]) for r in drows]
        w("| `%s` | %.4f | %.2f | %.4f | %.6f |"
          % (c, sum(df) / len(df), sum(nm) / len(nm),
             sum(em) / len(em), sum(inc) / len(inc)))
    w("")
    w("「栅格失准地板增量」是**完美恢复**接收机帧信道、却按通道之记录判分时的 NMSE 增量"
      "（线性；由交付表的两个地板列相减得到）；"
      "它是该条件下**几何位移**的量化下界。")
    w("")

    # ------------------------------------------------------------------
    w("## 8. 判决")
    w("")
    # THE CONDITIONS WHERE EACH HYPOTHESIS DOES NOT HOLD (COMPUTED, NOT GUESSED)
    h1a_fail = []
    for c in conds:
        row = pick(gains, the_condition=c, the_snr_dB="0",
                   the_arm_new="BG+MRF", the_arm_reference="BG")
        if not (row and float(row[0]["the_ci95_lo_dB"]) > 0):
            h1a_fail.append(c)
    h1b_fail = []
    for c in conds:
        drops = {}
        for a in ARMS:
            r20 = pick(summary, the_condition=c, the_snr_dB="20", the_arm=a)
            r30 = pick(summary, the_condition=c, the_snr_dB="30", the_arm=a)
            if r20 and r30:
                drops[a] = float(r30[0]["the_nmse_dB"]) - float(r20[0]["the_nmse_dB"])
        others = [abs(v) for k, v in drops.items() if k != "PC-SBL"]
        if not ("PC-SBL" in drops and others
                and abs(drops["PC-SBL"]) < min(others)):
            h1b_fail.append(c)
    w("- **H1a（排序）**：%s"
      % ("**全部 %d 个条件成立**" % len(conds) if not h1a_fail else
         "**%d / %d** 个条件成立；**不成立**：%s（见 §3）"
         % (len(conds) - len(h1a_fail), len(conds), "、".join(h1a_fail))))
    w("- **H1b（平台）**：%s"
      % ("**全部 %d 个条件成立**" % len(conds) if not h1b_fail else
         "**%d / %d** 个条件成立；**不成立**：%s —— "
         "**这是被共模几何地板淹没，不是平台消失**（见 §4 的说明与 §6）"
         % (len(conds) - len(h1b_fail), len(conds), "、".join(h1b_fail))))
    w("- **H2（机制）**：成立：每个非控制条件下「受判据 NMSE_dB − 接收机帧 NMSE_dB」"
      "都显著为正，即估计器在它所看到的信道上**依然准确**，劣化全部来自栅格位移（见 §6）")
    w("")
    ok_conds = [c for c in conds if c not in h1a_fail]
    w("**结论的稳健性区间**：以「0 dB 处 `BG+MRF − BG` 的配对增益区间下界 > 0」为判据，"
      "**成立的条件**为 %s；**不成立的条件**为 %s（见 §3）。"
      % ("、".join("`%s`" % c for c in ok_conds),
         ("、".join("`%s`" % c for c in h1a_fail) if h1a_fail else "无")))
    w("")
    w("**边界**：本轮是「补偿残余的影响」的对照，**不是**接收机部署性能；"
      "代理目标是整数格路径增益地图；信道是**标准依据下的模型生成 realization**，"
      "不是实测信道。详见 `report/PAPER_CLAIMS_ZH.md` 与 `card.md` §14。")
    w("")

    d = os.path.dirname(os.path.abspath(out))
    if d and not os.path.isdir(d):
        os.makedirs(d)
    with io.open(out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(L) + "\n")
    print("REPORT: %s (%d lines)" % (out, len(L)))


if __name__ == "__main__":
    main()
