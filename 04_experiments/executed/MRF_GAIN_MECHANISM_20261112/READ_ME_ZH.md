# 本轮要回答的问题

论文与本项目都使用 Ising 支撑先验与 BG 幅度先验，为什么结构收益不同？

本轮采用 academic-research-suite 的实验验证流程，范围是机制复现。
它不等同于论文 Fig.4/5 已全部对齐，也不重写本项目生产算法。

## 已直接验证的等价关系

在同一标量伪观测、图和参数下：论文的空腔概率乘本节点似然后的后验
与项目 `tud_bp` 输出的完整支撑后验一致。12 组配置最大差 3.22e-9；
系数后验均值最大差 1.07e-9，属于两边停止容差的差异。

对应关系：论文 alpha = 项目 eta；论文 beta = 项目的各向同性边耦合；
项目 `h0=-2*eta` 是同一二状态变量的对数优势，并非另一种 MRF。
参数学习、线性似然模块、图方向和阻尼可以不同，不能据此声称完整算法相同。

## 运行方式

在 MATLAB 中：

```matlab
cd('<WORKTREE>/MRF_GAIN_MECHANISM_20261112');
check_project_equivalence;
check_linear_module;
focus_run('full');
focus_profile_control;
check_bp_budget;
% Run analyze_results.py with the bundled Python, then:
make_focus_figures;
```

主结果在 `results_full`，静态空间概率对照在 `profile_control`，
论文/项目固定参数等价验证在 `equivalence`。

## 读数方式

- `paper_adjacency`：论文固定参数 MRF 对比逐节点边际匹配的独立 BG。
- `calibrated_adjacency`：相同训练集校准后，MRF 对比独立 BG。
- `correct_neighbors`：相同校准后，正确图对比固定随机置换图。
- `calibration_total`：校准 MRF 对比未经校准的论文固定参数 MRF。
- 正增益表示该对照中的 MRF/正确图/校准版本具有更低的平均线性 NMSE。

这些增益均为固定 SNR 下的 NMSE 纵向差，不能直接等同于论文报告的
固定目标 NMSE 所需的 SNR 横向节省。置信区间是逐条件探索性区间。

## 适用范围

项目补丁来自六算法实验实际保存的整数栅格 TDL-C 信道；不是分数信道。
把这些信道放入共同 Fourier 诊断算子，只能回答结构先验在该表示上是否有用。
不能将这些数值替换原来的生产曲线，也不能据此宣布某个完整算法优于另一个。

标准 ETU 的 9 抽头参数已核对。单音多普勒版本、全格分数泄漏版本、
J0 协方差的经典多普勒版本分别保留身份，不把其中任何一种默认当成作者源码。
详细预设与追加对照见 PROTOCOL.md。旧 V1/V2 的绝对性能结论不被本轮继承。
