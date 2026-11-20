"""Standard-library-only readout; no result selection or hidden failure filtering."""
from pathlib import Path
import csv, math, random, hashlib
from collections import Counter

ROOT = Path(__file__).resolve().parent

def read(p):
    with p.open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))

def key(r):
    return r['scene'], r['experiment'], float(r['snr_db']), int(r['ci'])

def mean(x):
    return sum(x)/len(x)

def gain(x,y):
    return 10*math.log10(mean(x)/mean(y))

def boot(x,y):
    rng=random.Random(300812); n=len(x); out=[]
    for _ in range(2000):
        ii=[rng.randrange(n) for _ in range(n)]
        out.append(gain([x[i] for i in ii],[y[i] for i in ii]))
    out.sort()
    return out[49],out[1949]

def main():
    res=ROOT/'results_full'
    samples=read(res/'samples.csv'); gains=read(res/'paired_gains.csv')
    features=read(res/'feature_summary.csv'); cfg=read(res/'configs.csv')
    profiles=read(ROOT/'profile_control'/'samples.csv')
    assert len(samples)==7*16*3*2*6
    assert len({key(r)+(r['arm'],) for r in samples})==len(samples)
    assert not any(int(r['failed']) for r in samples+profiles)
    assert all(math.isfinite(float(r['nmse'])) and float(r['nmse'])>=0 for r in samples+profiles)
    scenes=list(dict.fromkeys(r['scene'] for r in samples))
    pd={key(r):r for r in profiles}; out=[]
    for scene in scenes:
        for experiment in ['AWGN','TURBO']:
            for snr in [-10.,0.,10.]:
                group=[r for r in samples if r['scene']==scene and r['experiment']==experiment
                       and float(r['snr_db'])==snr and r['arm']=='MRF_TRAIN_CAL']
                group.sort(key=lambda r:int(r['ci']))
                p=[pd[key(r)] for r in group]
                assert all(abs(float(a['tau'])/float(b['tau'])-1)<1e-12 for a,b in zip(group,p))
                x=[float(r['nmse']) for r in p]; y=[float(r['nmse']) for r in group]
                lo,hi=boot(x,y)
                out.append(dict(scene=scene,experiment=experiment,snr_db=snr,
                                gain_db=gain(x,y),ci_low_db=lo,ci_high_db=hi,
                                mean_profile=mean(x),mean_cal_mrf=mean(y)))
    with (res/'secondary_profile_gains.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(out[0])); w.writeheader(); w.writerows(out)

    names={'SYNTH_CLUSTER':'人工聚簇','SYNTH_SHUFFLED':'相同系数随机打乱',
           'ETU9_SPECULAR_GRID':'ETU9 单音在格近似',
           'ETU9_SPECULAR_FRAC':'ETU9 单音全格泄漏',
           'ETU9_CLASSICAL_TF':'ETU9 经典多普勒时变',
           'PROJECT_PATCH':'本项目保存的 TDL-C 信道',
           'PROJECT_SHUFFLED':'本项目信道随机打乱'}
    def find(scene,contrast,experiment='TURBO',snr=0.):
        return next(r for r in gains if r['scene']==scene and r['contrast']==contrast
                    and r['experiment']==experiment and float(r['snr_db'])==snr)
    def val(r):
        return f"{float(r['gain_db']):+.2f} [{float(r['ci_low_db']):+.2f}, {float(r['ci_high_db']):+.2f}]"
    lines=['# MRF 收益机制：受控复现实验', '', '## Material Passport', '',
           '- 类型：代码实验与探索性统计解释；2026-11-12。',
           '- 状态：本轮机制实验已运行并校验；论文 Fig.4/5 完整数值复现仍未通过。',
           '- 范围：同一观测算子内替换先验；不声称代表生产 MCL 算法的最终性能。',
           '- 运行：`focus_run(\'full\')`，16 个训练信道、16 个评估信道/场景；',
           '  7 场景 × 2 实验 × 3 SNR × 6 主臂，共 4032 槽位；另有 672 个静态概率对照槽位。',
           '- 参数、种子、计数、原始线性 NMSE 均保留；旧 V1/V2/生产代码只读。', '',
           '## 直接验证：MRF 核心相同', '',
           '固定图、参数和伪观测后，论文空腔消息组合出的完整支撑后验与项目 tud_bp 一致。',
           '12 组检查最大支撑概率差 3.22e-9，系数均值差 1.07e-9。',
           '共用线性模块与显式高斯 LMMSE 的最大均值误差 1.20e-16、平均方差误差 1.39e-17；',
           '全导频 Turbo 与直接去噪最大差 3.43e-19。',
           'alpha 对应 eta，等方性 beta 对应两个方向相等的耦合。',
           '完整方法仍可能在线性似然、超参数学习、阻尼和图方向上不同。', '',
           '## 主对照：同一 Turbo 推断框架、每观测 SNR=0 dB', '',
           '数值为固定 SNR 的纵向 NMSE 增益，正值有利于 MRF/正确图。括号为配对逐条件 95% bootstrap 区间。', '',
           '| 场景 | 固定参数 MRF 对边际匹配 BG 的增益 | 校准 MRF 对校准 BG 的增益 | 正确邻接相对打乱邻接的增益 |',
           '|---|---:|---:|---:|']
    for scene in scenes:
        rows=[find(scene,c) for c in ['paper_adjacency','calibrated_adjacency','correct_neighbors']]
        lines.append('| '+names[scene]+' | '+' | '.join(val(r) for r in rows)+' |')
    lines += ['', '## 训练得到的参数与结构统计', '',
              'K99 是承载 99% 能量的最小格点数，不等于物理路径数或精确支撑。',
              'excess=P(邻点活跃|本点活跃)−P(活跃)，按 K99 掩模定义。', '',
              '| 场景 | K99 | 多普勒邻接 excess | 时延邻接 excess | alpha 校准值 | 活跃方差校准值 |',
              '|---|---:|---:|---:|---:|---:|']
    for scene in scenes:
        f=next(x for x in features if x['scene']==scene)
        c=next(x for x in cfg if x['scene']==scene and x['arm']=='MRF_TRAIN_CAL')
        lines.append(f"| {names[scene]} | {float(f['K99']):.1f} | {float(f['excess_k']):+.3f} | "
                     f"{float(f['excess_l']):+.3f} | {float(c['alpha']):.4f} | {float(c['sd2']):.5f} |")
    lines += ['', '## 追加对照：已知静态空间概率之后，邻接还剩多少价值？', '',
              '这个对照在冒烟后追加，属于二次探索。只从训练集学习逐节点活跃概率；',
              '其平均活跃率和幅度方差与校准 BG 相同。测试数据和噪声完全共享。', '',
              '| 场景 | 校准 MRF 相对逐节点概率 BG 的增益（Turbo, SNR=0 dB） |', '|---|---:|']
    for scene in scenes:
        r=next(r for r in out if r['scene']==scene and r['experiment']=='TURBO' and r['snr_db']==0.)
        lines.append(f'| {names[scene]} | {val(r)} |')
    rejects=Counter(); nonconv=Counter()
    for r in samples:
        rejects[r['arm']]+=int(r['rejected']); nonconv[r['arm']]+=int(r['bp_not_converged'])
    lines += ['', '## 数值诊断与边界', '',
              f"- 全部 {len(samples)} 个主槽位、{len(profiles)} 个追加槽位均有限；失败 0。",
              '- 拒绝更新按原样计数，不是删除样本；未收敛 BP 是预算内近似，不宣称精确后验。',
              '- 经典多普勒实现使用独立 Rayleigh 抽头的 J0 时间协方差；',
              '  单音多普勒和在格版本是单独命名的研究近似，不能替代作者未公开的实现。',
              '- 项目数据是已曝光的整数栅格 TDL-C；测试 ROI 捕获能量见 channel_features.csv。',
              '- 所有场景被放入共同 Fourier 算子，仅隔离先验收益；没有重跑原生产 MCL。',
              '- 对项目、谱形、幅度分布的结论只适用于这些诊断数据；不据此解释全部论文增益。', '',
              '| 主臂 | 总拒绝更新数 | BP 未达容差次数 |', '|---|---:|---:|']
    for arm in rejects:
        lines.append(f'| {arm} | {rejects[arm]} | {nonconv[arm]} |')
    budget_file=ROOT/'equivalence'/'bp_budget_sensitivity.csv'
    if budget_file.exists():
        budget=read(budget_file)
        worst=max(abs(float(x['change_db'])) for x in budget)
        assert not any(int(x['failed_150']) for x in budget)
        lines += ['', f'追加预算检查：人工簇、经典 ETU、本项目三场景的前4个评估信道（共{len(budget)}例），',
                  f'仅 SNR=0 dB；BP 30→150 次后最大 NMSE 改变 {worst:.3g} dB，',
                  '150次全部达到容差。这支持这些代表案例对扫描预算不敏感，不能代替全条件收敛证明。']
    lines += ['', '## 这些结果如何回答研究问题', '',
              '1. MRF核心相同已由公式映射与固定参数数值比较支持，不存在已被证明更强的另一套MRF。',
              '2. 真正的邻接收益存在：人工簇与项目真信道均有收益，同一系数集合打乱后收益消失。',
              '3. 固定数值不是普适设置：alpha=.4、方差1在单位能量约定下与训练得到的尺度差别很大；',
              '   不应将本文离线诊断参数直接搬入生产在线学习。',
              '4. 基线掌握的信息决定增益：项目例中MRF对标量BG有约1.4dB收益，',
              '   对训练逐格概率BG则未显示额外优势。它说明静态空间包络也能解释一部分增益，',
              '   不证明MRF无用。逐格先验只有16个训练样本，也可能过拟合；',
              '   随机打乱场景中该控制较差，因此须与边际匹配和打乱图主对照一起解读。',
              '5. 九条时延抽头不等于九个DD非零格。经典多普勒生成的扩散与单音格点模型有很不同的结构。',
              '6. 以上解释的是本轮受控机制，尚未量化作者发表曲线的各项因果贡献；',
              '   论文完整复现与生产UAMP/参数学习的交叉对照仍是后续工作。']
    lines += ['', '## 统计解释检查（11/11）', '',
              '1. 不混合不同场景，避免总体平均掩盖反向效应。',
              '2. 独立统计单位为信道；重复 SNR/算法不当作新增独立样本。',
              '3. 项目集已曝光，适用范围仅探索；不宣称无选择偏差的确认。',
              '4. 不按估计效果筛选信道或控制变量。',
              '5. 同时报告活跃率与条件邻接率，避免忽略基率。',
              '6. 不挑最差原图做前后比较；有配对基线。',
              '7. 失败未删除，计数完整；有限性全部核对。',
              '8. 全条件公开，区间未作多重比较校正，不作全局显著性宣称。',
              '9. 固定主设计；追加概率对照显式标为二次探索。',
              '10. 打乱邻接仅支持该实验内的受控效应，不外推成论文历史原因。',
              '11. 推断方向由先验干预确定，不用事后相关性冒充因果。', '',
              '## 论文完整复现仍需完成的工作', '',
              '核实作者信道生成与尺度、论文基线、图4合成先验及状态演化。',
              '已知支撑 LS 不是所有有偏或贝叶斯估计器的通用下界；',
              '不能以发表曲线低于 LS 断言论文不可能。完整对齐任务与本轮机制证据分别报告。', '',
              '标准 ETU 参数来源：',
              'https://www.etsi.org/deliver/etsi_ts/136100_136199/136104/12.11.00_60/ts_136104v121100p.pdf', '']
    (ROOT/'REPORT_ZH.md').write_text('\n'.join(lines),encoding='utf-8')
    # Snapshot exact source+protocol hashes for review and later reruns.
    paths=sorted(list((ROOT/'src').glob('*.m'))+list(ROOT.glob('*.m'))+list(ROOT.glob('*.py'))+[ROOT/'PROTOCOL.md'])
    with (res/'source_sha256.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.writer(f); w.writerow(['path','sha256'])
        for p in paths:
            w.writerow([p.relative_to(ROOT).as_posix(),hashlib.sha256(p.read_bytes()).hexdigest()])
    for scene in scenes:
        print(names[scene], 'paper adjacency', val(find(scene,'paper_adjacency')),
              'calibrated adjacency',val(find(scene,'calibrated_adjacency')))
    print('REPORT_WRITTEN',ROOT/'REPORT_ZH.md')

if __name__=='__main__':
    main()
