"""MD_PY_REF -- an INDEPENDENT Python reference implementation of the MD-EXP-001
model, used by the REPAIR round (EXP-20261128-MD-EXP001-REPAIR) as a second
implementation for the independent acceptance checks (P0 audit item V3).

It shares NO code with the MATLAB round. It implements:
  * the 4x4 open-boundary four-neighbour grid with the SAME node id convention
    (q = (k-1)*L + l, l varies fastest) and the SAME direction labelling
    (nu: k changes; tau: l changes) as the vendored md_grid.m;
  * the 0/1 model   p(t) ~ exp[ sum_i h_i t_i + b_nu T_nu + b_tau T_tau ];
  * exact enumeration over all 2^Q states with log-sum-exp normalisation;
  * a STRIPE TRANSFER MATRIX (a different algorithm from the enumeration);
  * a damped Newton solver for the marginal-matching field.

Every routine returns the diagnostics the acceptance gates need.
"""
import itertools
import math

import numpy as np

__all__ = [
    "make_grid", "exact", "stripe_logZ", "solve_marginal",
    "beta01", "kappa_from_b", "eta_from_pi0", "h_from_a", "logit",
]


# --------------------------------------------------------------------------
# the grid
# --------------------------------------------------------------------------
def make_grid(K=4, L=4):
    """The open-boundary four-neighbour grid, in the round's convention."""
    assert K * L <= 16, "this reference enumerates 2^Q states; Q must be <= 16"
    Q = K * L
    E_nu = []          # k changes, l fixed
    E_tau = []         # l changes, k fixed
    for k in range(1, K + 1):
        for l in range(1, L + 1):
            if k < K:
                E_nu.append(((k - 1) * L + l, k * L + l))
            if l < L:
                E_tau.append(((k - 1) * L + l, (k - 1) * L + l + 1))
    E_nu = np.array(E_nu, dtype=int) - 1      # 0-based
    E_tau = np.array(E_tau, dtype=int) - 1
    dnu = np.zeros(Q, int)
    dtau = np.zeros(Q, int)
    for (i, j) in E_nu:
        dnu[i] += 1
        dnu[j] += 1
    for (i, j) in E_tau:
        dtau[i] += 1
        dtau[j] += 1
    return dict(K=K, L=L, Q=Q, E_nu=E_nu, E_tau=E_tau,
                dnu=dnu, dtau=dtau, deg=dnu + dtau)


_STATE_CACHE = {}


def _states(Q):
    if Q not in _STATE_CACHE:
        idx = np.arange(2 ** Q, dtype=np.int64)
        B = np.zeros((2 ** Q, Q), dtype=np.float64)
        for b in range(Q):
            B[:, b] = (idx >> b) & 1
        _STATE_CACHE[Q] = B
    return _STATE_CACHE[Q]


# --------------------------------------------------------------------------
# parameterisation conversions (identical to the P0 audit section 3.1)
# --------------------------------------------------------------------------
def beta01(kappa):
    """0/1 coupling = 4 * Ising coupling."""
    return 4.0 * kappa


def kappa_from_b(b):
    return b / 4.0


def eta_from_pi0(pi0):
    """eta = -0.5*logit(pi0): the Ising field that makes E[t] = pi0 at kappa=0."""
    assert 0.0 < pi0 < 1.0
    return -0.5 * math.log(pi0 / (1.0 - pi0))


def h_from_a(G, a, kap_nu, kap_tau):
    """h_i = 2 a_i - 2 d^kappa_i  (the weighted degree, NOT the plain degree)."""
    a = np.asarray(a, dtype=float).ravel()
    assert a.size == G["Q"]
    return 2.0 * a - 2.0 * (G["dnu"] * kap_nu + G["dtau"] * kap_tau)


def logit(p):
    p = np.asarray(p, dtype=float)
    return np.log(p / (1.0 - p))


# --------------------------------------------------------------------------
# exact enumeration
# --------------------------------------------------------------------------
def exact(h, b_nu, b_tau, G=None):
    """Exact moments of the 0/1 model by flat enumeration.

    Returns a dict with marg (Q,), cov (Q,Q), ET_nu, ET_tau, logZ, norm_err.
    """
    if G is None:
        G = make_grid(4, 4)
    Q = G["Q"]
    B = _states(Q)
    lg = B @ np.asarray(h, dtype=float).ravel()
    if G["E_nu"].size:
        lg = lg + (B[:, G["E_nu"][:, 0]] * B[:, G["E_nu"][:, 1]]).sum(axis=1) * b_nu
    if G["E_tau"].size:
        lg = lg + (B[:, G["E_tau"][:, 0]] * B[:, G["E_tau"][:, 1]]).sum(axis=1) * b_tau
    mx = lg.max()
    w = np.exp(lg - mx)
    Z = w.sum()
    logZ = mx + math.log(Z)
    w = w / Z
    marg = w @ B
    Wm = w[:, None] * B
    cov = Wm.T @ B - np.outer(marg, marg)
    ET_nu = float(w @ ((B[:, G["E_nu"][:, 0]] * B[:, G["E_nu"][:, 1]]).sum(axis=1))) \
        if G["E_nu"].size else 0.0
    ET_tau = float(w @ ((B[:, G["E_tau"][:, 0]] * B[:, G["E_tau"][:, 1]]).sum(axis=1))) \
        if G["E_tau"].size else 0.0
    # the normalisation error measured the way the round measures it
    p = np.exp(lg - logZ)
    norm_err = float(abs(p.sum() - 1.0))
    return dict(marg=marg, cov=cov, ET_nu=ET_nu, ET_tau=ET_tau, logZ=logZ,
                norm_err=norm_err, p=p)


# --------------------------------------------------------------------------
# the stripe transfer matrix -- a DIFFERENT algorithm from the enumeration
# --------------------------------------------------------------------------
def stripe_logZ(h, b_nu, b_tau, G):
    """Exact logZ by a row-to-row transfer matrix (no 2^Q enumeration).

    A stripe is one nu-row k, holding the L tau spins.  Inside a stripe the
    coupling is b_tau (tau edges, l changes); between stripes it is b_nu (nu
    edges, k changes).  The transfer matrix is 2^L x 2^L.

    EVERYTHING is in the 0/1 scale of the round's canonical model
    p(t) ~ exp[ sum_i h_i t_i + b_nu T_nu + b_tau T_tau ]; the +-1 (Ising)
    form is NOT used here, because the pair term in the 0/1 scale is
    b_d * t_i * t_j and NOT (b_d/4) * s_i * s_j.
    """
    K, L = G["K"], G["L"]
    h = np.asarray(h, dtype=float).ravel()
    states = np.array(list(itertools.product([0.0, 1.0], repeat=L)))   # 0/1 spins

    # intra-stripe energy (the tau couplings, inside EVERY stripe)
    e_tau = np.zeros(len(states))
    for l in range(L - 1):
        e_tau += b_tau * states[:, l] * states[:, l + 1]

    def stripe_energy(k):
        e = e_tau.copy()
        for l in range(L):
            e += h[k * L + l] * states[:, l]
        return e

    # the inter-stripe coupling between stripe k-1 (state a) and stripe k (state b)
    inter = np.zeros((len(states), len(states)))
    for l in range(L):
        inter += b_nu * np.outer(states[:, l], states[:, l])

    f = np.exp(stripe_energy(0))
    for k in range(1, K):
        f = np.exp(stripe_energy(k)) * (f @ np.exp(inter))
    return float(np.log(f.sum()))
