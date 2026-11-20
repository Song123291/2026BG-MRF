from pathlib import Path
import csv
import hashlib
import json

root = Path(__file__).resolve().parent
before = list(csv.DictReader((root / 'frozen_sha_before.csv').open(encoding='utf-8-sig')))
for row in before:
    path = Path(row['Path'])
    digest = hashlib.sha256(path.read_bytes()).hexdigest().upper()
    assert digest == row['Hash'], f'Frozen source changed: {path}'
with (root / 'frozen_integrity.json').open('w', encoding='utf-8') as out:
    json.dump({'files_checked': len(before), 'changed_files': 0, 'all_sha256_match': True}, out, indent=2)

curves = list(csv.DictReader((root / 'curve.csv').open(encoding='utf-8-sig')))
gains = list(csv.DictReader((root / 'BG_vs_AniMRF_gain.csv').open(encoding='utf-8-sig')))
config = json.loads((root / 'config.json').read_text(encoding='utf-8-sig'))
names = config['names']
table = ['|算法|0 dB|5 dB|10 dB|15 dB|20 dB|25 dB|30 dB|', '|---|---:|---:|---:|---:|---:|---:|---:|']
for name in names:
    values = sorted((r for r in curves if r['algorithm'] == name), key=lambda r: float(r['pilot_snr_dB']))
    table.append('|' + name + '|' + '|'.join(f"{float(r['NMSE_linear_mean_dB']):.3f}" for r in values) + '|')
gain_table = ['|参考 SNR (dB)|BG NMSE − 各向异性 MRF NMSE (dB)|配对 bootstrap 95% 区间|', '|---:|---:|---|']
for r in gains:
    gain_table.append(f"|{r['pilot_snr_dB']}|{float(r['BG_minus_AniMRF_dB']):+.4f}|[{float(r['paired_CI95_low']):+.4f}, {float(r['paired_CI95_high']):+.4f}]|")
summary = (root / 'summary.txt').read_text()
persample = list(csv.DictReader((root / 'persample.csv').open(encoding='utf-8-sig')))
convergence = ['|算法|SNR (dB)|末轮相对更新量均值|超过 1e-3 的信道数|', '|---|---:|---:|---:|']
for name in names[:3]:
    for snr in (15, 30):
        vals = [float(r['final_relative_update']) for r in persample if r['algorithm'] == name and float(r['pilot_snr_dB']) == snr]
        convergence.append(f'|{name}|{snr}|{sum(vals)/len(vals):.4f}|{sum(v>1e-3 for v in vals)}/100|')
text = f'''# 物理 EVA 信道下 SNR–NMSE 验证

> **后续复核结论：本图未通过收敛与模型匹配要求，不能作为正式算法性能比较。** 请先阅读 [诊断报告](diagnosis/DIAGNOSIS_ZH.md)。原图和数据保留用于复现问题。

已在 MATLAB R2023b + Communications Toolbox 实机运行 100 个信道、7 个 SNR、7 个算法，共 4900 次估计。曲线见 [EVA_SNR_NMSE.png](EVA_SNR_NMSE.png)，可编辑 MATLAB 图见 EVA_SNR_NMSE.fig，矢量图见 EVA_SNR_NMSE.pdf。

## 冻结范围与调用身份

当前工程 `项目迁移/current_program_r2` 的 {len(before)} 个文件运行前后 SHA-256 全部一致。没有向当前冻结程序包覆盖压缩包内容。两个 ZIP 分别解压在本实验的 attached_complete 和 attached_patch；补丁 13 个文件与完整包对应文件逐字节相同。实际调用路径见 resolved_sources.txt。

物理信道、BG、各向同性与各向异性 MRF 调用用户提供的 eva_pq_new 代码。四个对比算法调用 D 盘当前冻结源文件：GMD-GAMP-SBL、UAMP-PC-SBL、UAMP-HB-VBI、UAMP-NIG-SBL。后三者是当前工程的先验派生 UAMP 版本。

旧冻结 BG+MRF 包装器使用固定 102 节点图，不能在新 182 节点物理窗上直接使用。本图的 BG/MRF 三条曲线来自上传包的新实验实现，采用固定初始先验，不是旧 BG+MRF 冻结链的复现，也不是现有精确条带 GEM 算法。

只通过调用参数把 PC 的 nD、HB 的 nL 从旧图的 6 改为新图的 14；这是时延网格维度适配。其他对比超参数使用当前 uamp5_config_v1 原值。上传 BG/MRF 的外层预算由 60 设为 30，与冻结对比算法的最大外层预算一致；GMD 内层 TA=TB=10，BP 上限 30。不同算法每次迭代的计算量不同，不解释为等计算量比较。

GMD 固定矩阵分解复用，单独记录在 gmd_factor.mat / protocol.mat；用相同输入与原冻结包装器比较，h_hat 逐位完全一致。分解耗时与求解耗时分开记录，不能用本次每样本 runtime 直接声称端到端速度优势。

## 信道、观测与统计口径

保留上传配置：EVA 九条路径 PDP、Jakes Doppler，载波 4 GHz，速度 80 km/h，子载波间隔 15 kHz；N=128、M=256、CP=24。物理时变通道由 comm.RayleighChannel 生成，经过 CP-OTFS 调制/解调；P=128 < Q=182，估计窗 k=-6:6、l=0:13，字典条件数约 9.2576。训练帧只包含 644 个已知 QPSK DD 符号，其余格为零。

横轴是导频符号能量参考 SNR，sigma2=10^(-SNR/10)；不是每次衰落下重设的实测接收 SNR。输出 persample.csv 同时保存 measured_snr_dB。每次只用一帧，无 L=64 平均。所有算法在每个信道/SNR 上接收相同 Y、A、sigma2。

真值 h 是物理时变 FIR 沿样本时间傅里叶展开后在 182 个候选格上的截断系数；NMSE 针对该 h，不是九条路径增益，也不是完整物理信道 NMSE。每条曲线先对 100 个线性 NMSE 求平均，再取 10log10；同时保存逐信道 dB 平均供对照。图中误差条为逐点 channel bootstrap 95% 区间，2000 次重采样。

本次固定种子：信道 261028501:261028600；噪声为 921028000+100*ic+is；bootstrap 921028999。未经独立开发集选参，不作为最终论文性能确认。BG/MRF 上传初始参数保持固定：活动方差 0.06、活动率 0.15、各向异性 beta_delay=0.05、beta_doppler=0.25、各向同性 beta=0.15、后验阻尼 0.25。MRF 耦合增大时先验边缘活动率也可能改变，因此差异不能全部归因于相关性收益。

## 结果（NMSE dB）

{chr(10).join(table)}

各向异性 MRF 与 BG 的差值正数表示 MRF 误差更低；区间是对共同信道做配对重采样得到的逐 SNR 区间。

{chr(10).join(gain_table)}

## 物理模型检查与解释边界

**收敛检查：上传 BG/MRF 在 30 轮末尚未稳定。** 代码记录的 rel(t)=norm(hNew-h)/norm(hNew) 在 15/30 dB 下仍约 0.3，详细如下。图中性能是固定 30 轮预算的快照，不能当作这些算法的收敛性能；高 SNR 回升既有模型失配，也可能有迭代不稳定或固定先验不适配的影响，不能仅凭这张图分离因果。本次遵循冻结调用范围，没有为了改善排序而改阻尼、先验或迭代更新。

{chr(10).join(convergence)}

上传 smoke 检查通过：OTFS/字典基函数一致性误差 3.56e-16、物理通道重构误差 2.74e-16、零耦合 MRF 与 BG 输出一致。全体运行统计如下：

```text
{summary.strip()}
```

注意：物理通道重构精确，并不意味着截断线性模型 A*h 精确。上述 model_residual 是无噪声接收值与 A*h 的相对范数误差；在部分信道上超出上传配置的 15% 演示阈值，窗口能量也可能低于 95%。本次保留了全部预先固定的 100 个信道，没有筛掉失配较大的样本。因此这张图应作为上传有限字典模型的探索性验证，尤其高 SNR 误差平台含模型失配，不能直接作为理想匹配模型下的算法上限或标准 EVA 最终结论。

## 复现

在 MATLAB 中执行：

```matlab
addpath('<WORKTREE>/eva_physical_validation_20261028');
run_eva_validation; % 有 checkpoint 时只恢复已有完成信道并重新统计
verify_eva_validation;
openfig('<WORKTREE>/eva_physical_validation_20261028/EVA_SNR_NMSE.fig');
```

重新绘图可只调用 stats_eva_validation。逐样本数据 persample.csv、曲线与置信区间 curve.csv、完整估计与共享输入 checkpoint.mat、核验结果 verification.json、运行日志 validation.log 均位于本目录。
'''
(root / 'REPORT_ZH.md').write_text(text, encoding='utf-8')
print(json.dumps({'frozen_files_checked':len(before), 'changed_files':0,'curve_rows':len(curves),'report':str(root/'REPORT_ZH.md')},ensure_ascii=False))
