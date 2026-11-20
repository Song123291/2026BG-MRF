# MRF gain mechanism experiment

Date: 2026-11-12. Purpose: distinguish adjacency gain from activity-rate and
amplitude-prior calibration, motivated by Zhang et al., ICCS 2018. This is a
controlled mechanism experiment, NOT a claim to reproduce published Fig.4/5.
V1/V2 and production code are read-only.

## Locked design (written before results)

- Six arms: paper alpha=beta=0.4, variance=1; independent BG with the same unary
  field; independent BG with the same per-node prior BP marginal; BG calibrated
  on training channels; MRF beta=0.4 with alpha calibrated to the same training
  activity rate and variance; the last MRF with a fixed randomly permuted graph.
- The likelihood-only message into the MRF uses equal odds (Eq.15). It NEVER
  contains the independent BG's activity rate. Each node's evidence enters its
  coefficient posterior once. BG marginal controls use neutral-likelihood BP.
- All six arms use identical observations, complex-noise variance, iterations,
  transforms and numerical policy within each case.
- Two experiments: direct complex AWGN pseudo-observations isolate Module B;
  unitary partial-2D-Fourier Turbo observations test feedback (50% pilots).
  Noise is calibrated by per-observed-sample energy; not by the disputed paper
  SNR label. The Turbo run uses 30 outer steps and 30 BP steps, no damping.
- Invalid extrinsic precision: keep previous input and count rejection. NaN or
  nonfinite final output: record failure, do not impute or drop.
- Synthetic pair: 80 coefficients in five 4x4 blocks on a 40x50 grid, and the
  exact same coefficient multiset uniformly permuted to remove clustering.
- ETU pair: standard 9-tap delays [0,50,120,200,230,500,1600,2300,5000] ns,
  powers [-1,-1,-1,0,0,0,-3,-5,-7] dB (TS36.104 B.2-3). Constant single
  Doppler per tap is an EXPLICIT specular research approximation, not the full
  classical-Doppler fading standard. Compare on-grid with full-grid fractional
  Dirichlet leakage (no truncation). N=42,M=128,T=.001,df=15000,fD=300.
- Before the full run, add ETU9_CLASSICAL_TF: independent complex Gaussian
  Rayleigh taps with covariance J0(2*pi*300*(t-t')), sampled by eigenvalue
  factorisation, with the same 9-tap PDP and ideal TF multiplicative model.
  It covers classical Doppler spreading, absent from the single-tone model.
  This is an explicit finite-grid implementation, not recovered author code.
- Project channels: read existing TEST_c111:126 for training, TEST_c151:166 for
  evaluation; use the 21x40 signed-Doppler candidate patch and its permutation.
  These are previously exposed exploratory data. These channels are placed in
  the SAME diagnostic operator as the other arms; this is NOT a comparison to
  the actual production MCL estimator or its original A matrix.
- Channels are normalised to unit patch energy. Record captured full-grid
  energy separately. Calibration: smallest support carrying 99% energy;
  rho=mean(K99/Q), active variance=mean(captured energy/K99). Those are diagnostic
  labels, not physical exact support or online oracle inputs.
- 16 training and 16 evaluation channels (smoke: 2 each). Three SNRs per
  experiment. Train/validation seeds are disjoint. Fixed beta, no tuning on
  evaluation output. Alpha is fitted by bisection to neutral BP mean marginal.
- Summaries: dB of mean LINEAR NMSE; paired channel bootstrap, 2000 resamples,
  for selected arm contrasts. Positive gain means the named MRF has lower MSE.
  Report all conditions and intervals. Exploratory intervals are pointwise,
  not family-wise significance claims. No cross-scenario pooling.

## Interpretation

Paper-MRF versus marginal-matched BG tests local adjacency beyond the marginal
prior. Calibrated MRF versus calibrated BG measures adjacency after shared
scalar calibration (finite-grid boundary marginals may still differ). Correct
versus permuted graph tests whether informative neighbors matter. A gain that
vanishes under scalar calibration cannot be credited wholly to adjacency.
Clustering/permutation effects under this operator do not prove causes in the
published paper or in the complete project system.

Source: https://www.etsi.org/deliver/etsi_ts/136100_136199/136104/12.11.00_60/ts_136104v121100p.pdf

## Secondary exploratory control

Added after the 2-channel smoke test, while primary full run was still running:
`focus_profile_control` learns a per-node activity profile from the SAME 16
training channels (K99 masks), with two pseudocount channels centered on the
scalar training rate. Mean prior activity and active variance equal the scalar
BG control. This tests whether static delay/Doppler occupancy statistics can
explain apparent adjacency gain. The evaluation data/noise are exactly reused;
no evaluation-dependent tuning. Report separately from the locked primary arms.
