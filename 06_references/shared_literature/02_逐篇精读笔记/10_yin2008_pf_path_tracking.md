# 10 · Yin, Steinböck, Kirkelund, Pedersen, Blattnig, Jaquier, Fleury, *IEEE ICC* 2008, pp. 920–924

> **Tracking of Time-Variant Radio Propagation Paths using Particle Filtering**
> Xuefeng Yin（Aalborg University）, Gerhard Steinböck, Gunvor Elisabeth Kirkelund, Troels Pedersen,
> Peter Blattnig, Alain Jaquier（armasuisse）, Bernard H. Fleury（Aalborg University / ftw / ARC）
> DOI: 978-1-4244-2075-9/08/$25.00（IEEE ICC 2008）
> 原文提取：`03_literature/raw_text/yin2008_pf_path_tracking.txt`（pdftotext -layout；**矩阵与求和下标被提取器丢失**，引用需回原 PDF 核对）

> **本篇与本项目的关系**：**不是 OTFS 信道估计文献**，属信道探测/传播测量方法学。
> 收录理由只有一个：**P2-5（补一个"支撑随帧变化"的场景）**需要一种比 birth-death 植入更物理的建模方式，
> 而本篇提供的**连续状态空间模型**正好是一种候选范式。

---

## 1. 一句话概括

用**粒子滤波（PF）**跟踪宽带 MIMO 信道探测中时变路径的参数
（时延、AoD、AoA、多普勒频率、复幅度，及其变化率）；
针对宽带探测"后验高度集中 ⇒ 预测粒子抓不住概率质量"的问题，
设计了一个**附加重采样步骤**；实测中**每路径 5 个粒子**即可稳定跟踪，
甚至能在传统 SAGE 检测不到路径的区间继续跟踪。

---

## 2. 状态空间模型

### 2.1 状态向量（式 1）

\[
\boldsymbol\theta_k=[\boldsymbol\rho_k^T,\ \boldsymbol\phi_k^T,\ \boldsymbol\Delta_k^T]^T
\]

| 块 | 含义 | 维度 |
|---|---|---|
| \(\boldsymbol\rho_k=[\tau_k,\theta_{1,k},\theta_{2,k},\nu_k,\varphi_k]^T\) | 位置：时延、AoD、AoA、多普勒频率、复幅度 \(\varphi_k=[\lvert\varphi_k\rvert,\arg\varphi_k]^T\) | 6 |
| \(\boldsymbol\phi_k=[\tau_k,\theta_{1,k},\theta_{2,k},\nu_k]^T\) | 位置（不含幅度） | 4 |
| \(\boldsymbol\Delta_k=[\dot\tau_k,\dot\theta_{1,k},\dot\theta_{2,k},\dot\nu_k]^T\) | 变化率 | 4 |

### 2.2 转移（式 3–5）

\[
\boldsymbol\theta_k=\mathbf F\,\boldsymbol\theta_{k-1}+\mathbf v_k
\]

- \(\mathbf F\) 为分块对角：位置块 = 单位阵 + 变化率块（常速），
  变化率块 = 单位阵（常速保持），幅度块 = 单位阵；
- 驱动 \(\mathbf v_k\) 的各分量是**独立高斯** \(\mathcal N(0,\sigma^2(\cdot))\)，
  方差 \(\sigma^2(\cdot)\) **预先设定**。

> ★ 这是一个**一阶线性 + 高斯扰动**的连续状态空间模型，
> 与本项目"支撑固定"的 NTN-TDL 设定形成对照：
> **它把"哪些时延行被占据"变成随时间漂移的连续量**，而不是每帧独立重采样。

### 2.3 观测模型（式 6–7）

\[
y_{k,m_1,m_2}(t)=x_{k,m_1,m_2}(t;\boldsymbol\theta_k)+n_{k,m_1,m_2}(t)
\]

\[
x_{k,m_1,m_2}(t;\boldsymbol\theta_k)=\varphi_k\,e^{j2\pi\nu_k t}
c_{1,m_1}(\theta_{1,k})\,c_{2,m_2}(\theta_{2,k})\,u(t-\tau_k)
\]

- 噪声为谱高 \(\sigma_n^2\) 的零均值高斯过程；
- \(y_k\) 与过去观测**条件独立**（给定 \(\boldsymbol\theta_k\)）⇒ 可用序贯蒙特卡洛。

---

## 3. 粒子滤波框架

### 3.1 初始化

用**传统 SAGE** 的参数估计初始化粒子状态；从第 3 个观测期开始跟踪；
变化率由第 1、2 次观测的 SAGE 估计之差给出。

### 3.2 预测（式 8–11）

\[
\boldsymbol\theta_k^i=\boldsymbol\theta_{k-1}^i+\mathbf w_k^i,\qquad
\boldsymbol\rho_k^i=\boldsymbol\rho_{k-1}^i+\boldsymbol\Delta_k^i
\]

\[
\boldsymbol\varphi_k^i=\frac{(\mathbf s_k^i)^H\mathbf y_k}{\|\mathbf s_k^i\|^2}
\]

（幅度用**解析解**，不采样。）

### 3.3 重要性权重（式 12–13）

\[
w_k^i=\frac{w_{k-1}^i\,p(y_k|\theta_k^i)}{\sum_{i=1}^{I}w_{k-1}^i\,p(y_k|\theta_k^i)}
\]

\[
p(y_k|\theta_k)\approx\exp\!\Big(-\tfrac{1}{2\sigma_n^2}\|y_k-\theta_k s_k\|^2\Big)
\]

### 3.4 ★★ 附加重采样（本篇的真正贡献）

**动机**：宽带 MIMO 探测的时-空采样量巨大 ⇒ 后验 \(p(\theta_{1:k}|y_{1:k})\) **高度集中**
（参数空间维度高达 14（镜面路径）～28（色散路径））；
路径参数演化后，预测粒子可能**过于弥散**而抓不住概率质量。
- 朴素解法（大量粒子）**复杂度不可接受**；
- 视觉机器人定位领域的既有做法（假设噪声方差偏大 / 在参数空间均匀撒粒子 / 多假设）
  **会让加权粒子不再逼近真实后验**，产生伪影。

**本文的做法**（Step 2，两种技术结合）：

1. 用**观测的一个子集** \(\tilde y_k\) 重算权重（因样本更少 ⇒ 后验 \(p(\theta_k|\tilde y_k,y_{1:k-1})\) 较不集中 ⇒ 更多粒子获得显著权重）：
   \[
   \tilde w_k^i\ \propto\ \exp\big(\log p(y_k|\theta_k^i)\big)\cdot\frac{w_{k-1}^i}{\sum_j w_{k-1}^j}
   \]
2. 若权重仍全部不显著（低于 \(\max\{\tilde w\}-3\)）：
   找出显著权重的粒子集合 \(A\)，从 \(p(\theta_k|\theta_{k-1}|j(A_d))\) **生成新粒子替换低权重粒子**，
   并按式 (15) 重新分配权重 \(w_{k-1}^i=J(i)\,w_{k-1}^{j(i)}\)（\(J(i)\) 为由第 \(j(i)\) 个粒子派生的新粒子数）。

**Step 3**：常规重采样（权重换成 \(w_k^i\)，观测换成完整 \(y_k\)）。
**Step 4**：后验估计 \(\hat p(\theta_{1:k}|y_{1:k})=\sum_i w_k^i\delta(\theta_k-\theta_k^i)\)，\(\hat\theta_k=\sum_i w_k^i\theta_k^i\)。

---

## 4. 实验结果

| 参数 | 值 |
|---|---|
| 探测设备 | Elektrobit **Propsound CS** 宽带 MIMO 信道探测器，TDM 切换 |
| 阵列 | Tx、Rx 各 2 个 9 单元**圆阵** |
| 场景 | 长走廊，Tx 以 ≈0.5 m/s 向 Rx 移动 7.5 m；Rx 在金属门后 ⇒ **无 LOS** |
| 数据 | 100 个连续 burst，共 **26.93 s** |
| PF 设置 | **每路径 5 个粒子**；\(\sigma_\tau=1.5\) ns、\(\sigma_{\theta_1}=\sigma_{\theta_2}=4°\)、\(\sigma_\nu=5\) Hz |

**结论**：

1. PF 的时延/多普勒轨迹与 SAGE 估计**基本一致**；
2. **在 SAGE 检测不到路径的区间（burst [82,100] 的 Path 3）PF 仍能跟踪**；
3. 估计出的路径演化特征与重建的环境几何**自洽**（Fig. 4 的几何草图与表中的 AoA/AoD/多普勒吻合）；
4. **PF 复杂度低于 SAGE**；
5. 轨迹抖动的原因分析：路径彼此靠近时的粒子误导向、方差参数设置偏大、粒子数偏少。

---

## 5. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P2-5 补** | ★ **"支撑随帧变化"的一种连续参数化范式**：把"哪些时延行被占据 / 每行增益多大"建模为**常速 + 高斯扰动**的状态空间，逐帧推进 | `04_experiments/plans/` 的场景设计；`01_constraints/00_dd_research_idea.md` §8.3 |
| **P1-23** | **NTN-TDL 支撑固定是一个简化**：实测论文用 birth-death 植入 SCM，本项目 NTN 剖面支撑固定 ⇒ **场景比论文更简单**，需要额外补一个更难的（见 P2-5） | 仿真规划 |
| **P1-24** | **"跟踪"与"逐帧估计"的关系**：本项目是逐帧独立估计；若 NTN 场景下帧间相关性显著，序贯滤波（KF/EKF/PF）是一条**未探索的对照轴** | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §13 基线清单 |

### 明确不采纳

| 不采纳 | 原因 |
|---|---|
| **粒子滤波本身** | 本项目观测是**线性**（稀疏恢复），且是逐帧独立估计，序贯蒙特卡洛没有优势，还带来延迟。 |
| **AoA/AoD 维度的建模** | 本项目是 DD 域矩阵估计，不涉及角域。 |
| **状态空间模型作为主模型** | ⚠️ **与项目硬约束的边界问题**：一阶线性 + 高斯驱动在形式上仍是**一阶马尔可夫**过程。`01_constraints/00_dd_research_idea.md` §3.6 与 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §12 禁止的是"MC / HMM / Markov **结构**"（即离散的**状态转移矩阵**）；本文的模型是**连续状态的随机游走**，没有离散状态集。**本篇只能作为【C 类·模型变更】候选登记，是否越界须由用户裁决。** |

---

## 6. 引用与可追溯

- 原文：`03_literature/raw_text/yin2008_pf_path_tracking.txt`（442 行）
- BibTeX：`bibliography/references.bib` → `yin2008pf`（本轮新增）
- 说明：本篇是**本库第一篇非 OTFS 的文献**，收录级别与核心四篇不同：
  它在 `synthesis/30_related_work_map.md` 里原本也不在册（那是"OTFS 相关工作"地图），
  本轮按"项目外部发现、尚未纳入"清单登记并收编。
