from pathlib import Path
import csv
import hashlib

folder = Path(__file__).resolve().parent
root = folder.parent
rows = list(csv.DictReader((folder / 'summary.csv').open(encoding='utf-8-sig')))
tab = ['|观测模型|算法|轮数|30 dB NMSE (dB)|末轮相对更新均值|', '|---|---|---:|---:|---:|']
for r in rows:
    if r['snr_dB'] == '30' and r['damping'] == '0.25':
        tab.append(f"|{r['model']}|{r['algorithm']}|{r['T']}|{float(r['mean_NMSE_dB']):.4f}|{float(r['mean_final_rel']):.4f}|")
prior = list(csv.DictReader((folder / 'prior_marginals.csv').open(encoding='utf-8-sig')))
prior_text = '\n'.join(f"- {r['algorithm']}: {100*float(r['no_evidence_mean_activity']):.3f}%" for r in prior)
original = list(csv.DictReader((root/'frozen_sha_before.csv').open(encoding='utf-8-sig')))
assert all(hashlib.sha256(Path(r['Path']).read_bytes()).hexdigest().upper() == r['Hash'] for r in original)
text = f'''# EVA 程序复核：原性能图尚不成立

原图对应的计算确实执行，逐样本 NMSE 和汇总值能够复核；但模型匹配与非线性迭代收敛都未通过，不能把它作为算法收敛性能的结论。上一轮在这些问题存在时仍扩展到 100 信道并出性能图，流程过早。本次保留原始图/数据，只新增诊断，不改用户 ZIP、冻结算法或历史结果。

## 1. 物理通道和估计模型不闭合

上传 eva_pq_case.m 的物理接收值来自 comm.RayleighChannel，而真值 h 只截取样本时间傅里叶系数的 k=-6:6、l=0:13。因此实际观测是 y=A*h+e+w，求解器却只传入 w 的方差。全体 100 信道的相对模型残差均值为 16.05%，63 个超过 15%。物理重构误差很小只能证明物理通道的 FIR 重构正确，不能证明截断字典 A*h 覆盖真实接收。

诊断固定使用原数据的前 10 个信道（没有按好坏选择）、0/15/30 dB、原 BG/MRF 参数和同一噪声。由记录的时域噪声种子重新生成 w，经原 OTFS 接收变换取得观测噪声；physical 使用已保存的接收 Y，matched 只将无噪声部分替换为 A*h。matched 是用于隔离误差的数学对照，不能冒充修复后的完整物理 EVA 链。

在这 10 个信道的 30 dB 下，遗漏项 e 的平均观测功率约为所传噪声方差的 31.81 倍。各向异性 MRF 的 30 轮 NMSE 在 physical 为 -5.6065 dB，matched 为 -14.5762 dB。可见物理字典失配对高 SNR 误差有很大影响。仅增加 SNR 并不减少 e；按极小噪声解释 e 可能导致过拟合，这一机制可解释高 SNR 回升，但本对照没有证明它是唯一原因。

## 2. 不只是 30 轮不够，延长到 300 轮仍有振荡

保持上传的 posterior_damping=0.25，分别运行 30、60、300 轮（60 是上传原默认预算）。

{chr(10).join(tab)}

表中的相对更新是原实现 norm(hNew-h)/norm(hNew)，衡量新后验提议与当前估计的差。300 轮后仍约 0.1--0.3，尚未趋于固定点。预先固定的信道 1 的 300 轮轨迹也有持续振荡。matched 对照同样没有稳定，说明不能把不收敛完全归因于物理字典失配。

还在同一诊断集上检查了 damping=0、0.75、0.95 的 300 轮运行，没有得到可普遍通过的稳定设置；这些是定位试验，没有挑一组好看的值覆盖原图，也没有把诊断数据用作独立测试集。仅增加轮数、随意增强阻尼都不足以证明修复。

## 3. 低 SNR 的 MRF 增益不是纯粹的相关性收益

三个分支虽然都设置 prior_active=0.15，但它实际转换为同一个外场 logit。加入 Ising 边以后，边缘活动率会改变。将观测证据设为近零（y=0，sigma2=1e12），输出平均活动率如下：

{prior_text}

因此 BG 与 MRF 的有效稀疏度并未对齐。原图低 SNR 的改善不能全部解释为 MRF 捕获簇结构，也可能包含更强收缩带来的效果。要隔离相关性，应先按明确协议匹配先验边缘活动率，或说明采用的是不同先验配置。

## 4. 目前没有证据把问题归为 FFT、NMSE 或一个确定的符号错误

原 OTFS 基函数与物理 FIR 重构检查通过；逐样本误差已独立重算，最大绝对差约 2.7e-15。另做高斯先验极限检查：把 BG 活动率设为近 1，分别用原阻尼 0.25 和无阻尼运行 300 轮，结果相对精确 LMMSE 解的误差均约 2.4e-12，末轮变化约 1e-15。这支持线性核心在该检查下的实现一致性；它不证明稀疏 BG/MRF 非线性迭代在当前矩阵与先验下收敛。

上传的新 BG/MRF 实现新增了对 g、h、方差的阻尼，也没有调用当前冻结 BG+MRF 的原生产链。当前证据尚未定位到某一行确定的代数错误；不能未经证明就把阻尼更新称为唯一 bug。

## 结论与处理

原图应作为失败诊断保留，撤回其作为有效算法性能对比的用途。应先使物理字典遗漏误差相对最高 SNR 的噪声足够小，或建立明确的遗漏项模型；再验证 BG/MRF 的非线性求解收敛和先验对照公平性。严格匹配的 y=A*h+w 可用于算法单元验证，但与完整物理 EVA 波形结果必须区分。待这些检查通过后，使用新固定随机种子重新画正式曲线，保留冻结对比算法。

诊断图：[EVA_DIAGNOSIS.png](EVA_DIAGNOSIS.png)。逐样本和汇总见 persample.csv / summary.csv；高斯检查见 gaussian_limit.csv，先验检查见 prior_marginals.csv。入口为上一级 diagnose_eva.m 和 conclude_eva_diagnosis.m。冻结包 {len(original)} 个文件重新核对 SHA-256，仍全部一致。
'''
(folder/'DIAGNOSIS_ZH.md').write_text(text, encoding='utf-8')
print(str(folder/'DIAGNOSIS_ZH.md'))
