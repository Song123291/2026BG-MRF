from pathlib import Path
import sys, csv, json, math
sys.path.insert(0, r'<USER>\.codex\tmp\proposal_plot_deps')
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib import font_manager as fm
from matplotlib.patches import Rectangle, FancyArrowPatch

OUT=Path(__file__).parent
ROOT=Path('<WORKTREE>/项目迁移/results')
fm.fontManager.addfont('C:/Windows/Fonts/msyh.ttc')
fm.fontManager.addfont('C:/Windows/Fonts/msyhbd.ttc')
plt.rcParams.update({'font.family':'Microsoft YaHei','font.size':11,'axes.unicode_minus':False,
    'axes.spines.top':False,'axes.spines.right':False,'svg.fonttype':'path','savefig.facecolor':'white'})
BLUE='#245b8a'; RED='#ad4938'; GREEN='#397b5c'; GRAY='#555555'
def rows(path):
    with path.open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
def save(fig,name):
    fig.savefig(OUT/(name+'.png'),dpi=320,bbox_inches='tight',pad_inches=.12)
    fig.savefig(OUT/(name+'.svg'),bbox_inches='tight',pad_inches=.12)
    plt.close(fig)
def clean(ax):
    ax.grid(True,color='#dddddd',lw=.6,alpha=.8);ax.set_axisbelow(True)
def db(a):return 10*np.log10(np.mean(a))

# Experimental figure 1: the current 168-node window; candidates shortlisted before SELECT_VAL.
p=ROOT/'ANISO_JOINT_OFFLINE_CALIB_20261017'/'VAL_PER_SAMPLE.csv'
rr=rows(p); snrs=list(range(0,31,5))
ids=['ISO_C001','ISO_C024','ANISO_C038']
labels=['原各向同性：α=0.4，βν=βτ=0.3','各向同性参照：α=0.2，βν=βτ=0.4','各向异性：α=0.2，βν=0.5，βτ=0.3']
curves=[]
for cid in ids:
    curves.append(np.array([db([float(r['nmse_lin']) for r in rr if r['candidate_id']==cid and float(r['snr_db'])==s]) for s in snrs]))
assert all(sum(r['candidate_id']==cid and float(r['snr_db'])==0 for r in rr)==300 for cid in ids)
fig,ax=plt.subplots(1,2,figsize=(10.6,4.45));fig.subplots_adjust(wspace=.34,bottom=.24,top=.88)
for a in ax:clean(a);a.set_xlabel('每导频标称信噪比 SNRp / dB');a.set_xticks(snrs)
for y,l,c,m in zip(curves,labels,[GRAY,BLUE,RED],['o','s','^']):ax[0].plot(snrs,y,marker=m,color=c,label=l,lw=1.5,ms=4.5)
ax[0].set_title('（a）不同结构先验的估计误差',fontsize=12)
ax[0].set_ylabel('NMSE / dB（线性误差比先平均）');ax[0].legend(fontsize=8.5,loc='upper right',framealpha=.96)
ax[1].plot(snrs,curves[0]-curves[2],'o-',color=BLUE,label='相对原各向同性基线')
ax[1].plot(snrs,curves[1]-curves[2],'s--',color=RED,label='相对同 α、同平均耦合的参照')
ax[1].axhline(0,color='black',lw=.9);ax[1].set_ylabel('NMSE 改善量 / dB（正值表示改善）')
ax[1].set_title('（b）差异放大后的先验增益',fontsize=12);ax[1].legend(fontsize=9,loc='upper right')
fig.text(.5,.055,'21×8 候选窗口；300 个选择验证信道；64 次重复快拍平均\n展示预先冻结候选的点估计；本轮未通过逐信噪比判据，不能宣称各向异性具有稳定优势',ha='center',fontsize=9,color=GRAY)
save(fig,'实验图A_整数网格结构先验对比')

# Experimental figure 2: published per-cell ordinary cluster-bootstrap CIs, no fabricated data.
rr=rows(ROOT/'BGMRF_OFFGRID_P1'/'DEV_GAIN_TABLE.csv')
fig,ax=plt.subplots(figsize=(8.5,4.6));fig.subplots_adjust(left=.12,right=.97,top=.87,bottom=.27)
for offset,alpha,color,marker in [(-.7,'0.25',BLUE,'o'),(.7,'0.45',RED,'s')]:
    subset=[r for r in rr if r['scope']=='CELL' and r['alpha_list']=='{'+alpha+'}']
    subset.sort(key=lambda r:float(r['snr_list'].strip('{}')))
    xx=np.array([float(r['snr_list'].strip('{}')) for r in subset])+offset
    yy=np.array([float(r['G_b_dB']) for r in subset]);lo=np.array([float(r['G_b_lo95']) for r in subset]);hi=np.array([float(r['G_b_hi95']) for r in subset])
    ax.errorbar(xx,yy,yerr=[yy-lo,hi-yy],fmt=marker+'-',capsize=4,color=color,lw=1.6,label='分数偏移幅度上限 a = '+alpha)
ax.axhline(0,color='black',lw=1);clean(ax);ax.set_xticks([10,20,30]);ax.set_xlim(7,33)
ax.set_xlabel('实验信噪比 / dB');ax.set_ylabel('偏移更新带来的算子 NMSE 改善量 / dB')
ax.set_title('分数多普勒偏移更新的初步实验',fontsize=13,pad=13);ax.legend(fontsize=10,loc='upper left')
fig.text(.5,.065,'30 个开发信道；完整物理信道算子误差；正值表示偏移更新优于固定零偏移\n误差棒为已有 95% 信道簇 bootstrap 区间；未校正多重比较；a = 0.45 含结构受限情形\n六组条件合并改善量为 −0.0599 dB；本轮未进入独立确认',ha='center',fontsize=9,color=GRAY)
save(fig,'实验图B_分数多普勒偏移更新')

# Experimental figure 3: newest independent CONFIRM data only; do not reuse superseded S1 labels.
rr=rows(ROOT/'MRF_NS_ANISO_20261019'/'CONFIRM'/'S4_CONFIRM_PER_SAMPLE.csv')
cc=[]
for arm in ['OLD_MRF','STATIC_NS_ISO']:
    cc.append(np.array([db([float(r['nmse_lin']) for r in rr if r['arm']==arm and float(r['snr_db'])==s]) for s in snrs]))
assert all(sum(r['arm']==arm and float(r['snr_db'])==0 for r in rr)==400 for arm in ['OLD_MRF','STATIC_NS_ISO'])
gain=cc[0]-cc[1]
stored=rows(ROOT/'MRF_NS_ANISO_20261019'/'CONFIRM'/'S4_CONFIRM_GAINS_PER_SNR.csv')[1]
assert np.max(np.abs(gain-np.array([float(stored[f'gain_{s}dB']) for s in snrs])))<1e-7
fig,ax=plt.subplots(1,2,figsize=(10.6,4.4));fig.subplots_adjust(wspace=.33,bottom=.25,top=.87)
for a in ax:clean(a);a.set_xticks(snrs);a.set_xlabel('每导频标称信噪比 SNRp / dB')
for y,l,c,m in zip(cc,['原 MRF 基线','含时延位置偏置的各向同性 MRF'],[GRAY,BLUE],['o','s']):ax[0].plot(snrs,y,marker=m,color=c,label=l,ms=4.5)
ax[0].set_ylabel('NMSE / dB（线性误差比先平均）');ax[0].set_title('（a）独立确认集上的估计误差',fontsize=12);ax[0].legend(fontsize=8.5)
ax[1].bar(snrs,gain,width=2.9,color=[BLUE if g>=0 else RED for g in gain],edgecolor='white');ax[1].axhline(0,color='black',lw=.9)
ax[1].set_ylabel('位置偏置候选相对原基线的改善量 / dB');ax[1].set_title('（b）不同信噪比下的改善与退化',fontsize=12)
ax[1].set_ylim(-.57,.37)
for x,y in zip(snrs,gain):ax[1].text(x,y+(.018 if y>=0 else -.018),f'{y:+.3f}',ha='center',va='bottom' if y>=0 else 'top',fontsize=8)
fig.text(.5,.06,'400 个独立确认信道；参数预先冻结；仅比较本轮实际执行的两个模型\n合并改善量 +0.0826 dB，但最差信噪比退化 0.4323 dB，未通过完整确认判据',ha='center',fontsize=9,color=GRAY)
save(fig,'实验图C_位置偏置独立确认')

# Diagrams are drawn as vector objects, with the same content exported to PNG and SVG.
def canvas(size=(10,6)):
    fig,ax=plt.subplots(figsize=size);fig.subplots_adjust(0,0,1,1);ax.set_xlim(0,10);ax.set_ylim(0,6);ax.axis('off');return fig,ax
def box(ax,x,y,w,h,title,sub='',fs=12):
    ax.add_patch(Rectangle((x,y),w,h,facecolor='white',edgecolor='#222222',lw=1.15))
    if sub:
        ax.text(x+w/2,y+h*.65,title,ha='center',va='center',fontsize=fs)
        ax.text(x+w/2,y+h*.28,sub,ha='center',va='center',fontsize=fs-2,color='#444444')
    else:ax.text(x+w/2,y+h/2,title,ha='center',va='center',fontsize=fs,linespacing=1.6)
def arrow(ax,points,label=None,xy=None,fs=10):
    for a,b in zip(points[:-2],points[1:-1]):ax.plot([a[0],b[0]],[a[1],b[1]],color='#222222',lw=1.05)
    ax.add_patch(FancyArrowPatch(points[-2],points[-1],arrowstyle='-|>',mutation_scale=12,lw=1.05,color='#222222',shrinkA=0,shrinkB=1))
    if label:ax.text(*xy,label,ha='center',va='center',fontsize=fs,bbox={'facecolor':'white','edgecolor':'none','pad':1})

fig,ax=canvas((10,6.3))
box(ax,2.1,5.12,5.8,.64,'LEO-OTFS 传播与观测模型','公共运动补偿、分数多普勒与时变时延')
arrow(ax,[(5,5.12),(5,4.87),(2.6,4.87),(2.6,4.62)])
arrow(ax,[(5,4.87),(7.4,4.87),(7.4,4.62)])
box(ax,.55,3.92,4.1,.7,'研究内容一  结构化信道估计','分数多普勒与非平稳各向异性 BG-MRF')
box(ax,5.35,3.92,4.1,.7,'研究内容二  动态信道估计','时变时延、运动学约束与 MP 软信息')
for x,titles in [(.55,[('整数网格基准与结构先验','独立 BG、各向同性及各向异性 MRF'),('参数化泄漏字典与偏移更新','UAMP/BP 推断及连续偏移估计')]),(5.35,[('动态前向模型与参数可辨识性','时延变化率与几何多普勒关系'),('仅导频估计与数据辅助迭代','软均值、软方差及可靠性控制')])]:
    arrow(ax,[(x+2.05,3.92),(x+2.05,3.55)])
    box(ax,x,2.85,4.1,.7,*titles[0],fs=11.5)
    arrow(ax,[(x+2.05,2.85),(x+2.05,2.48)])
    box(ax,x,1.78,4.1,.7,*titles[1],fs=11.5)
    arrow(ax,[(x+2.05,1.78),(x+2.05,1.35),(5,1.35),(5,1.02)])
box(ax,2.1,.28,5.8,.74,'统一仿真评价与独立消融','NMSE、参数误差、BER、运行时间及适用条件')
save(fig,'框图1_总体技术路线')

fig,ax=canvas((10,6))
box(ax,2.7,5.02,4.6,.69,'导频观测与参数化字典 A(ε)','输入观测、噪声方差及分数偏移初值')
box(ax,3.25,3.78,3.5,.66,'UAMP 线性观测模块')
box(ax,3.25,2.18,3.5,.8,'BG 非线性后验模块','活动概率、信道均值与方差')
box(ax,7.55,2.18,2.2,.8,'MRF-BP 模块','α(i)、βν、βτ',fs=11)
box(ax,.25,2.18,2.2,.8,'有界偏移更新','固定后验下更新 ε',fs=11)
box(ax,3.25,.63,3.5,.7,'收敛判断与估计输出','候选系数、活动概率及偏移')
arrow(ax,[(5,5.02),(5,4.44)])
arrow(ax,[(4.25,3.78),(4.25,2.98)],'伪观测及方差',(4.15,3.4),9)
arrow(ax,[(5.8,2.98),(5.8,3.78)],'后验均值及方差',(6.05,3.4),9)
arrow(ax,[(6.75,2.76),(7.55,2.76)])
ax.text(7.15,3.18,'活动似然',ha='center',fontsize=9)
arrow(ax,[(7.55,2.4),(6.75,2.4)])
ax.text(7.15,1.91,'支撑先验',ha='center',fontsize=9)
arrow(ax,[(3.25,2.56),(2.45,2.56)])
arrow(ax,[(1.35,2.98),(1.35,5.36),(2.7,5.36)],'更新字典',(1.35,4.0),10)
arrow(ax,[(5,2.18),(5,1.33)])
ax.text(5,.12,'拟采用的整体流程；分数偏移更新与结构先验贡献仍需独立验证',ha='center',fontsize=10,color=GRAY)
save(fig,'框图2_BG_MRF与分数偏移推断')

fig,ax=canvas((10,6))
box(ax,.4,4.86,2.1,.76,'星地运动预测','时延变化率等信息',fs=11)
box(ax,3.5,4.86,3,.76,'接收观测与已知导频',fs=12)
box(ax,7.5,4.86,2.1,.76,'动态前向模型','补偿后的传播参数',fs=11)
box(ax,3.1,3.47,3.8,.76,'运动约束下的信道初估','先验证仅导频动态估计')
arrow(ax,[(5,4.86),(5,4.23)])
arrow(ax,[(1.45,4.86),(1.45,3.85),(3.1,3.85)])
arrow(ax,[(8.55,4.86),(8.55,3.85),(6.9,3.85)])
box(ax,3.1,2.08,3.8,.76,'MP 数据符号检测','由接收观测和当前信道获取符号后验')
arrow(ax,[(5,3.47),(5,2.84)])
box(ax,3.1,.67,3.8,.76,'可靠性控制与数据辅助更新','软均值、软方差及不确定性加权',fs=11.5)
arrow(ax,[(5,2.08),(5,1.43)])
arrow(ax,[(6.9,1.05),(9.0,1.05),(9.0,3.85),(6.9,3.85)])
ax.text(8.2,2.45,'更新信道\n与动态参数',ha='center',va='center',fontsize=10,linespacing=1.6)
ax.text(5,.14,'拟开展的研究方案；通过消融实验分别评价运动约束与软信息反馈',ha='center',fontsize=10,color=GRAY)
save(fig,'框图3_运动约束与MP软信息辅助估计')

summary={'SELECT_VAL_168':{'channels':300,'snr':snrs,'curves_nmse_db':{k:v.tolist() for k,v in zip(ids,curves)}},
         'CONFIRM':{'channels':400,'snr':snrs,'per_snr_gain_db':gain.tolist()},
         'sources':[str(p),str(ROOT/'BGMRF_OFFGRID_P1'/'DEV_GAIN_TABLE.csv'),str(ROOT/'MRF_NS_ANISO_20261019'/'CONFIRM'/'S4_CONFIRM_PER_SAMPLE.csv')]}
(OUT/'数据核对.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf-8')
print('Created 6 PNG + 6 SVG figures; source row counts and CONFIRM gains verified.')
