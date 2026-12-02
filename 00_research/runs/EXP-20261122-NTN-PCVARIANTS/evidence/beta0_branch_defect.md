# 证据：未修复的 `v3_pc_mstep.m` 在 `beta == 0` 分支上**崩溃**（本轮的执行前发现）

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
