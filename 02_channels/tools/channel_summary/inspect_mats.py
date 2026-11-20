import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / '_channel_summary_tools'))
import numpy as np
from scipy.io import loadmat
ROOT = Path(__file__).resolve().parents[1]
paths = [
'channel_research_integer_20261026/all_candidates.mat',
'channel_heatmaps_20261028/data/TDL-C_1000ns.mat',
'channel_heatmaps_20261028/data/SCM_UMiNLOS_fc3p5_fd1875_DS1000.mat',
'channel_tdlc_pertap_doppler_20261110/data/model_B_per_tap_spectra.mat',
'channel_tdlc_tapdoppler_integral_20261110/data/TAPDOP_FD1875.mat',
'channel_tdlc_ray_doppler_20261110/data/RAY_DS500_N64.mat',
'channel_tdlc_physical_expansion_20261110/data/all_cases.mat',
'channel_tdlc_B_final_20261111/data/channel.mat',
'channel_tdlc_B_physical_20261111/data/channel_P2.mat',
'channel_tdlc_Bplus_cluster_20261111/data/channel_Bplus.mat',
'channel_tdlc_angle_aware_dd_20261111/data/channel.mat',
'channel_tdlc_joint_cluster_20261111/data/channel_joint.mat',
'channel_tdlc_fractional_heatmap_20261111/data/tdlc_fractional_pilot_response.mat',
'channel_tdlc_ray_fractional_quick_20261111/data/tdlc_ray_fractional_dd_response.mat',
'channel_tdlc_ray_integer_delivery_20261111/integer_dd_response.mat',
'eva_pq_channel_figs_20261102/channel_structure_corrected.mat',
'项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/runs/LEO_NTN_CHANNEL_V1/truth/channel_truth.mat',
]
def desc(x, depth=0):
    if isinstance(x, dict):
        return {k:desc(v,depth+1) for k,v in x.items() if not k.startswith('__')} if depth<3 else list(x.keys())
    if isinstance(x,np.ndarray):
        if x.dtype==object:
            return {'shape':x.shape,'first':desc(x.flat[0],depth+1)}
        return f'{x.dtype} {x.shape}'
    if isinstance(x,list):
        return {'len':len(x),'first':desc(x[0],depth+1)} if x else []
    return str(x)[:120]
for p in paths:
    print('\n['+p+']')
    try:
        print(desc(loadmat(ROOT/p,simplify_cells=True)))
    except Exception as e: print(type(e).__name__,str(e))
