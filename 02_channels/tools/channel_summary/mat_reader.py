from pathlib import Path
import sys
TOOLS = Path(__file__).resolve().parents[1] / '_channel_summary_tools'
if TOOLS.exists(): sys.path.insert(0, str(TOOLS))
import numpy as np
from scipy.io import loadmat
import h5py

def read_mat(path):
    if not h5py.is_hdf5(path):
        return {k:v for k,v in loadmat(path,simplify_cells=True).items() if not k.startswith('__')}
    with h5py.File(path, 'r') as f:
        def read(x):
            if isinstance(x,h5py.Group):
                return {k:read(v) for k,v in x.items() if not k.startswith('#')}
            a=x[()]
            cls=x.attrs.get('MATLAB_class',b'')
            if cls==b'char': return ''.join(chr(int(v)) for v in a.T.ravel() if v)
            if h5py.check_dtype(ref=a.dtype) is not None:
                vals=[read(f[r]) if r else None for r in a.T.ravel()]
                return vals[0] if len(vals)==1 else vals
            if a.dtype.names and set(a.dtype.names)>={'real','imag'}:
                a=a['real']+1j*a['imag']
            a=a.T
            return a.item() if a.size==1 else np.squeeze(a)
        return {k:read(v) for k,v in f.items() if not k.startswith('#')}
